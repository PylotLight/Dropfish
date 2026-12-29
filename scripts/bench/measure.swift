import CoreGraphics
import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(2)
}

var stdinPipes: [Pipe] = []

func runningDropfishPids() -> [String] {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
    p.arguments = ["-x", "Dropfish"]
    let pipe = Pipe()
    p.standardOutput = pipe
    p.standardError = FileHandle.nullDevice
    do {
        try p.run()
    } catch {
        return []
    }
    p.waitUntilExit()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    guard let raw = String(data: data, encoding: .utf8) else { return [] }
    return raw.split(whereSeparator: { $0.isWhitespace }).map(String.init)
}

func liveGuard(binary: String, config: String) {
    let env = ProcessInfo.processInfo.environment
    guard env["DROPFISH_LIVE_TESTS"] == "1" else {
        fail(
            "measure: refusing live app probe: opt-in missing; set DROPFISH_LIVE_TESTS=1 (or run scripts/bench.sh --live-app)"
        )
    }
    let pids = runningDropfishPids()
    guard !config.isEmpty else {
        fail("measure: refusing live app probe without an isolated --config path")
    }
    let configURL = URL(fileURLWithPath: config).standardizedFileURL
    let home = env["HOME"] ?? ""
    var forbidden: [String] = []
    if !home.isEmpty {
        forbidden.append(URL(fileURLWithPath: home).appendingPathComponent(".config/dropfish/config.toml").standardizedFileURL.path)
    }
    if let xdg = env["XDG_CONFIG_HOME"], !xdg.isEmpty {
        forbidden.append(URL(fileURLWithPath: xdg).appendingPathComponent("dropfish/config.toml").standardizedFileURL.path)
    }
    if forbidden.contains(configURL.path) {
        fail("measure: refusing live app probe with the real Dropfish config (\(configURL.path)); pass a temporary path")
    }
    guard FileManager.default.fileExists(atPath: configURL.deletingLastPathComponent().path) else {
        fail("measure: temp config directory does not exist: \(configURL.deletingLastPathComponent().path)")
    }
    if !pids.isEmpty {
        fail(
            "measure: refusing live app probe: another Dropfish instance is running (pid \(pids.joined(separator: " "))); quit Dropfish first"
        )
    }
    _ = binary
}

func cpuSeconds(pid: Int32) -> Double? {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/bin/ps")
    p.arguments = ["-p", "\(pid)", "-o", "cputime="]
    let pipe = Pipe()
    p.standardOutput = pipe
    p.standardError = FileHandle.nullDevice
    do {
        try p.run()
    } catch {
        return nil
    }
    p.waitUntilExit()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    guard let raw = String(data: data, encoding: .utf8) else { return nil }
    let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    if text.isEmpty { return nil }
    var total = 0.0
    for part in text.split(separator: ":") {
        guard let v = Double(part) else { return nil }
        total = total * 60.0 + v
    }
    return total
}

func windowVisible(pid: Int32) -> Bool {
    guard
        let list = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID
        ) as? [[String: Any]]
    else { return false }
    for w in list {
        guard let owner = w[kCGWindowOwnerPID as String] as? Int, owner == Int(pid) else {
            continue
        }
        if let bounds = w[kCGWindowBounds as String] as? [String: Any],
            let width = bounds["Width"] as? Double,
            let height = bounds["Height"] as? Double,
            width >= 200.0 && height >= 100.0
        {
            return true
        }
    }
    return false
}

func launch(binary: String, config: String) -> Process {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: binary)
    // Live probes only pass --config. Never pass a command flag: the default shell is fish,
    // and bash syntax would run in the user's session instead of an isolated probe.
    let arguments = ["--config", config]
    guard !arguments.contains("--cmd") else {
        fail("measure: refusing to pass --cmd to a live Dropfish probe")
    }
    p.arguments = arguments
    let tmpDir = URL(fileURLWithPath: config).deletingLastPathComponent().path
    var env = ProcessInfo.processInfo.environment
    env["HOME"] = tmpDir
    env["XDG_CONFIG_HOME"] = tmpDir
    env["TMPDIR"] = tmpDir
    env["SHELL"] = "/bin/sh"
    p.environment = env
    let stdinPipe = Pipe()
    stdinPipes.append(stdinPipe)
    p.standardInput = stdinPipe
    p.standardOutput = FileHandle.nullDevice
    p.standardError = FileHandle.nullDevice
    do {
        try p.run()
    } catch {
        fail("measure: failed to launch \(binary): \(error)")
    }
    return p
}

func stop(_ p: Process) {
    if p.isRunning { p.terminate() }
    let deadline = Date().addingTimeInterval(2.0)
    while p.isRunning && Date() < deadline { usleep(10_000) }
    if p.isRunning { kill(p.processIdentifier, SIGKILL) }
    p.waitUntilExit()
}

func waitForWindow(pid: Int32, timeoutSeconds: Double) -> Double? {
    let t0 = DispatchTime.now().uptimeNanoseconds
    let deadline = t0 + UInt64(timeoutSeconds * 1_000_000_000.0)
    while DispatchTime.now().uptimeNanoseconds < deadline {
        if windowVisible(pid: pid) {
            let t1 = DispatchTime.now().uptimeNanoseconds
            return Double(t1 - t0) / 1_000_000.0
        }
        usleep(2000)
    }
    return nil
}

func median(_ values: [Double]) -> Double {
    if values.isEmpty { return 0.0 }
    let sorted = values.sorted()
    return sorted[sorted.count / 2]
}

func jsonNumber(_ value: Double, decimals: Int = 3) -> String {
    return String(format: "%.\(decimals)f", value)
}

func runColdStart(binary: String, config: String, runs: Int) {
    var samples: [Double] = []
    for _ in 0..<runs {
        let p = launch(binary: binary, config: config)
        let ms = waitForWindow(pid: p.processIdentifier, timeoutSeconds: 10.0)
        stop(p)
        if let ms = ms { samples.append(ms) }
        usleep(300_000)
    }
    let list = samples.map { jsonNumber($0) }.joined(separator: ",")
    let skipped = samples.isEmpty ? "true" : "false"
    print(
        "{\"cold_start_ms\":[\(list)],\"cold_start_ms_median\":\(jsonNumber(median(samples))),\"runs\":\(samples.count),\"skipped\":\(skipped)}"
    )
}

func readCpu(pid: Int32, attempts: Int = 5) -> Double? {
    for _ in 0..<attempts {
        if let value = cpuSeconds(pid: pid) { return value }
        usleep(100_000)
    }
    return nil
}

func runIdle(binary: String, config: String, seconds: Double) {
    let p = launch(binary: binary, config: config)
    guard waitForWindow(pid: p.processIdentifier, timeoutSeconds: 10.0) != nil else {
        stop(p)
        print(
            "{\"idle_cpu_percent\":0,\"idle_cpu_seconds\":0,\"seconds\":0,\"covered\":false,\"skipped\":true}"
        )
        return
    }
    usleep(1_500_000)
    guard let c0 = readCpu(pid: p.processIdentifier) else {
        stop(p)
        fail("measure: could not read CPU time")
    }
    let t0 = Date()
    usleep(UInt32(seconds * 1_000_000))
    guard let c1 = readCpu(pid: p.processIdentifier) else {
        stop(p)
        fail("measure: could not read CPU time")
    }
    let elapsed = Date().timeIntervalSince(t0)
    let cpuSecondsUsed = max(0.0, c1 - c0)
    let cpuPercent = elapsed > 0 ? cpuSecondsUsed / elapsed * 100.0 : 0.0
    stop(p)
    print(
        "{\"idle_cpu_percent\":\(jsonNumber(cpuPercent)),\"idle_cpu_seconds\":\(jsonNumber(cpuSecondsUsed)),\"seconds\":\(jsonNumber(elapsed)),\"covered\":false,\"skipped\":false}"
    )
}

let args = Array(CommandLine.arguments.dropFirst())
guard args.count >= 3 else {
    fail("usage: measure <coldstart|idle> <binary> <config> [runs|seconds]")
}
let mode = args[0]
let binary = args[1]
let config = args[2]
liveGuard(binary: binary, config: config)
switch mode {
case "coldstart":
    let runs = args.count > 3 ? (Int(args[3]) ?? 5) : 5
    runColdStart(binary: binary, config: config, runs: max(1, runs))
case "idle":
    let seconds = args.count > 3 ? (Double(args[3]) ?? 30.0) : 30.0
    runIdle(binary: binary, config: config, seconds: max(1.0, seconds))
default:
    fail("measure: unknown mode \(mode)")
}

import AppKit
import CoreGraphics
import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(2)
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
    p.arguments = ["--config", config]
    p.standardInput = FileHandle.nullDevice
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

func runIdle(binary: String, config: String, seconds: Double) {
    let p = launch(binary: binary, config: config)
    guard waitForWindow(pid: p.processIdentifier, timeoutSeconds: 10.0) != nil else {
        stop(p)
        print(
            "{\"idle_cpu_percent\":0,\"idle_cpu_seconds\":0,\"seconds\":0,\"covered\":false,\"skipped\":true}"
        )
        return
    }
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    app.finishLaunching()
    let screen = NSScreen.main ?? NSScreen.screens[0]
    let cover = NSWindow(
        contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
    cover.level = .screenSaver
    cover.isOpaque = true
    cover.backgroundColor = .black
    cover.ignoresMouseEvents = true
    cover.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
    cover.orderFrontRegardless()
    RunLoop.current.run(until: Date().addingTimeInterval(1.5))
    guard let c0 = cpuSeconds(pid: p.processIdentifier) else {
        cover.orderOut(nil)
        stop(p)
        fail("measure: could not read CPU time")
    }
    let t0 = Date()
    RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    guard let c1 = cpuSeconds(pid: p.processIdentifier) else {
        cover.orderOut(nil)
        stop(p)
        fail("measure: could not read CPU time")
    }
    let elapsed = Date().timeIntervalSince(t0)
    let cpuSecondsUsed = max(0.0, c1 - c0)
    let cpuPercent = elapsed > 0 ? cpuSecondsUsed / elapsed * 100.0 : 0.0
    cover.orderOut(nil)
    RunLoop.current.run(until: Date().addingTimeInterval(0.2))
    stop(p)
    print(
        "{\"idle_cpu_percent\":\(jsonNumber(cpuPercent)),\"idle_cpu_seconds\":\(jsonNumber(cpuSecondsUsed)),\"seconds\":\(jsonNumber(elapsed)),\"covered\":true,\"skipped\":false}"
    )
}

let args = Array(CommandLine.arguments.dropFirst())
guard args.count >= 3 else {
    fail("usage: measure <coldstart|idle> <binary> <config> [runs|seconds]")
}
let mode = args[0]
let binary = args[1]
let config = args[2]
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

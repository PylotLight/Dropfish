# Releasing Dropfish

Dropfish has two separate build paths:

- **Local dev builds** — `./scripts/build.sh` in a worktree. Produces
  `out/Dropfish` and `out/Dropfish.app` on your Mac, never uploads or publishes
  anything, and is what you use while developing (`./scripts/run.sh` launches
  it). `.cache/`, `out/`, and `release/` are gitignored.
- **Release builds** — `.github/workflows/release.yml`, run manually from
  GitHub Actions on an online self-hosted ARM64 Mac runner when one is
  available, otherwise on GitHub-hosted `macos-26` (arm64). Builds the same
  app, stamps the release version into `Info.plist`, signs it, packages
  `Dropfish-<version>-mac-arm64.zip`, publishes GitHub Release `v<version>` with
  that asset, and updates `Casks/dropfish.rb` in
  [PylotLight/homebrew-tap](https://github.com/PylotLight/homebrew-tap).

## Installing a release

```bash
brew tap PylotLight/tap
brew install dropfish
```

The cask installs `Dropfish.app` into `~/Applications/Dropfish.app` and requires
macOS 26 or later on Apple silicon. Release builds are signed ad-hoc (or with
the optional release certificate) and are **not notarized**. Because an ad-hoc
signed app is suspended by Gatekeeper while quarantined, the cask's
`postflight_steps` runs `xattr -cr ~/Applications/Dropfish.app` after install so
`brew install` leaves a launchable app. If you install the zip manually and
macOS reports the app is damaged or refuses to open it, run:

```bash
xattr -cr ~/Applications/Dropfish.app
```

## CI

`.github/workflows/ci.yml` runs on every push to `main`, every pull request, and
manual dispatch:

0. `runner_select` (on `ubuntu-latest`) queries the repository's
   `actions/runners` API for an online self-hosted runner with labels
   `self-hosted` + `macOS` + `ARM64` (or `self-hosted` + `dropfish-ci`). If one
   is online the macOS job runs on `["self-hosted","macOS","ARM64"]`; otherwise
   it falls back to GitHub-hosted `["macos-26"]`. The same selection runs in
   `release.yml`. The runners API requires `Administration: read`, which the
   workflow `GITHUB_TOKEN` cannot have, so the step uses a PAT secret when
   present: `RUNNER_STATUS_TOKEN` (optional dedicated fine-grained PAT with
   Administration: read on this repo), else `HOMEBREW_TAP_TOKEN`, else
   `GITHUB_TOKEN` (which 403s and falls back to `macos-26`).
1. Checks out the commit with plain git. On the self-hosted runner the work
   directory persists between runs, so the checkout resets the origin URL,
   force-checks out the exact commit, and runs
   `git clean -qffdx -e .cache -e out` to drop everything except the Blood
   checkout and build outputs (`release/` and stray files are removed).
2. Installs Blood **0.0.25** for macOS arm64 via `scripts/install-blood.sh`,
   which downloads `blood-0.0.25-macos-arm64.tar.gz` and verifies it against
   `SHA256SUMS.txt` from the same release, then sets `BLOOD_BIN`. A previously
   verified toolchain in `~/.blood/toolchains/v0.0.25` is reused.
3. Runs `scripts/bootstrap.sh` (pinned upstream checkout + patch stack). It
   fingerprints `upstream.lock` plus every `patches/*.patch` into
   `.cache/blood/.dropfish-patch-fingerprint`: when the fingerprint matches it
   skips re-applying patches; when the stack changes it resets `.cache/blood`
   (`git checkout -- . && git clean -fdq`) and re-applies all patches from clean.
4. Runs `blood check apps/bterm` and `blood test apps/bterm` in `.cache/blood`.
5. Runs `scripts/build.sh`, which removes the previous `out/Dropfish` and
   `out/Dropfish.app` before building so a failed build cannot leave stale
   outputs behind (Blood's incremental cache in `~/.cache/blood` keeps rebuilds
   fast), then signs and verifies `out/Dropfish.app` with the local
   `Fish Apps Release Signing` identity when it exists in the keychain, else
   ad-hoc signs it.
6. Uploads `out/Dropfish.app` as the `Dropfish.app` workflow artifact (zipped
   with `ditto` so executable bits and symlinks survive the round trip).

## Cutting a release

### One-time setup: repository secrets

Add secrets in **Settings → Secrets and variables → Actions → New repository
secret**:

| Secret | Required? | What |
| --- | --- | --- |
| `HOMEBREW_TAP_TOKEN` | **Yes, for live releases** | Fine-grained personal access token scoped to `PylotLight/homebrew-tap` with **Contents: Read and write**. The workflow's own `GITHUB_TOKEN` cannot push to another repository. Without it a live release stops at the preflight step with an explicit error naming this secret; dry runs do not need it. |
| `CSC_LINK` | Optional | Base64-encoded `.p12` code-signing identity (same convention as Surffish). When present with `CSC_KEY_PASSWORD`, the workflow imports it into an ephemeral keychain and signs `Dropfish.app` with it (used on GitHub-hosted runners). |
| `CSC_KEY_PASSWORD` | Optional | Password for the `.p12` in `CSC_LINK`. |

Signing order: the imported `CSC_LINK` identity when configured; otherwise the
local `Fish Apps Release Signing` identity when it exists in the keychain
(`security find-identity -v -p codesigning`), which is the case on the
self-hosted Mac runner; otherwise ad-hoc. Signing with the stable identity keeps
the macOS TCC Input Monitoring grant across updates (an ad-hoc signature changes
on every build and loses the grant). Release builds are not notarized. The
cask caveat says the app is signed with the `Fish Apps Release Signing` identity
when available (`CSC_LINK` on hosted runners; ad-hoc only as a last resort) and
is not notarized. The cask's `postflight_steps` clears `com.apple.quarantine` on
the installed app so Homebrew installs launch without manual steps; the caveat
keeps the `xattr -cr ~/Applications/Dropfish.app` instruction for manual zip
installs.

### Dispatch the workflow

The `release` workflow is `workflow_dispatch` only, and GitHub only exposes
`workflow_dispatch` workflows that exist on the default branch (`main`). Merge
the workflow to `main` before dispatching it.

1. Go to **Actions → release → Run workflow**.
2. Branch: `main`.
3. `version`: `0.1.0` (an explicit `X.Y.Z`, optionally `X.Y.Z-beta.1`) or
   `patch` / `minor` / `major`. A bump keyword is applied to the latest `v*`
   tag on origin, or to `CFBundleShortVersionString` in `config/Info.plist`
   when no tags exist yet.
4. `dry_run`: leave checked first to build, package, sign, and render the cask
   without publishing. Uncheck it for the live release.

A live run:

1. Builds `Dropfish.app` with Blood 0.0.25 and stamps `CFBundleShortVersionString`
   (and `CFBundleVersion`) with the release version.
2. Signs the binary and bundle (`CSC_LINK` identity if configured, else the
   local `Fish Apps Release Signing` identity if present, else ad-hoc) and
   verifies the signature.
3. Zips `out/Dropfish.app` with `ditto` to
   `release/Dropfish-<version>-mac-arm64.zip` and computes its SHA-256.
4. Creates GitHub Release `v<version>` (or uploads the asset to an existing
   release for that tag) with the zip attached.
5. Renders `Casks/dropfish.rb` from `Casks/dropfish.rb.tmpl` and pushes it to
   `PylotLight/homebrew-tap` as `dropfish <version>` via `scripts/update-tap.sh`.
6. Uploads the zip, rendered cask, and `release-info.txt` as a workflow
   artifact for inspection.

Then verify:

```bash
gh release view v0.1.0 --repo PylotLight/Dropfish
brew update && brew install dropfish
```

## Scripts

All scripts are plain bash and runnable locally:

```bash
# Install/verify Blood 0.0.25 and print the executable path
./scripts/install-blood.sh

# Render the cask from the template (prints to stdout without --out)
./scripts/render-cask.sh --version 0.1.0 --sha256-arm64 <64-hex> [--out PATH]

# Update the tap from a published zip's SHA-256
./scripts/update-tap.sh --version 0.1.0 --sha256-arm64 <64-hex> \
    [--tap-dir DIR] [--remote URL] [--dry-run]

# Full release pipeline (dry run builds + packages + renders the cask only)
./scripts/release.sh --version 0.1.0 --dry-run
```

`scripts/update-tap.sh` needs `HOMEBREW_TAP_TOKEN` for a live push (or
`--tap-dir` pointing at an existing tap checkout, or `--remote` for a custom
clone URL). Without any of those it exits non-zero with the exact secret name
to add, so a live release never silently leaves the tap stale.

## Notes

- The repository is public, so the cask's release asset URL
  (`https://github.com/PylotLight/Dropfish/releases/download/v#{version}/Dropfish-#{version}-mac-arm64.zip`)
  downloads without authentication. If the repository were ever made private
  again, anonymous `brew install` would fail on that URL; the tap would need a
  different distribution path (or authenticated download) before releases could
  be installed by Homebrew.
- Release builds never touch the local worktree's `out/` or `.cache/`; local
  dev builds never create releases, tags, or tap commits.
- The self-hosted runner (`mac-dropfish`) is registered with labels
  `self-hosted`, `macOS`, `ARM64`, `dropfish-ci` and runs as the logged-in user
  from `~/.actions-runner-dropfish` (launchd service). It needs Xcode CLT/clang,
  git, `gh`, and network access to GitHub; `scripts/install-blood.sh` still
  installs/verifies its own Blood 0.0.25 copy. When the runner is offline or
  busy, `runner_select` falls back to GitHub-hosted `macos-26`.
- CI and release keep `.cache/blood` and `out/` on the self-hosted runner, so
  warm runs skip the Blood clone and patch re-apply; a patch-stack change
  invalidates the fingerprint and re-applies from clean, and a cold run (no
  `.cache/blood`) still works from scratch. `release.yml` uses the same
  checkout and `scripts/build.sh` path.

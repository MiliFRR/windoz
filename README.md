# windoz

**Run Windows PC games locally on iOS and iPadOS.**

windoz is a Windows game launcher and runtime app for jailed **iPhone** and **iPad** (iOS/iPadOS 26+, sideloaded). It is a **fork of [Madeira](https://github.com/willfaust/Madeira)** that keeps Madeira's translation and graphics engine stack while adding a redesigned SwiftUI app experience, native store integrations, background downloads, and per-game configuration.

> **Upstream credit:** windoz builds directly on the incredible work of Will Faust and contributors in **[Madeira](https://github.com/willfaust/Madeira)**. All core Windows/x86-64 emulation, Wine ARM64EC, FEX-Emu, DXMT, and D3D12 engine components come from the pinned `madeira` submodule and its runtime forks.

---

## Features

- **Run unmodified x86-64 Windows games on iOS & iPadOS** — no jailbreak and no cloud streaming; games execute locally on Apple Silicon via JIT.
- **Steam & Epic Games integration** — sign in natively to browse your library, pull cover art, view Steam achievements and friends, and download supported games directly into the Windows prefix.
- **Local & EA game import** — import DRM-free Windows game folders or `.exe` executables from the Files app (including EA titles that ship a standalone 64-bit executable).
- **Console-friendly UI for iPhone & iPadOS** — clean dark-mode interface with featured continue-playing cards, live engine/JIT status bar, adaptive library grids, search & store filtering, and physical controller navigation.
- **Full game session host** — Metal presentation (`CAMetalLayer`), frame pacing/VSync control, eco mode, swap-tier memory backing, resolution scaling, touch/trackpad mouse input, hardware keyboard forwarding, and on-screen or physical Xbox/PlayStation controller support (XInput slot 0).
- **Built-in JIT setup & LiveContainer support** — bundles `WindozJITHelper` (`StikJIT`) and on-device pairing (`rppairing`), plus automatic LiveContainer detection and JIT script staging.
- **Multiple launch modes** — Direct executable launch, **Doz Dock**, or Steam desktop mode (with both `aarch64-windows` and `arm64ec-windows` farms bundled).

---

## Engine Stack (from Madeira)

windoz reuses Madeira's runtime pipeline and ObjC/C bridge layer from the pinned `madeira/` submodule:

| Component | Role |
|---|---|
| **[Wine](https://github.com/willfaust/wine)** (`ARM64EC` + `aarch64-windows`) & `wineserver` | Windows API compatibility layer and in-process service thread |
| **[FEX-Emu](https://github.com/willfaust/FEX)** | Fast x86-64 → ARM64 JIT binary translation |
| **[DXMT](https://github.com/willfaust/dxmt)** | Direct3D 11 translation layer over Apple Metal |
| **Madeira D3D12 core** | Native Direct3D 12 runtime bridge (`madeira_d3d12.dll`) |
| **Madeira Dock** | Windows desktop/launcher handoff used by Doz Dock |
| **Madeira bridges** (`WineProcessBridge`, `WineServerBridge`, `FEXBridge`, `JITAllocator`, `PrefixExtractor`, `IOSDisplayShim`, `Winios`, `PadOutput`) | iOS/iPadOS process hosting, JIT pool allocation, Metal display shim, audio, and XInput gamepad forwarding |
| **StikJIT** + **`rppairing`** | On-device JIT activation helper extension and iOS pairing library |

For a deeper technical breakdown, see [docs/ENGINE.md](docs/ENGINE.md) and [docs/DOZDOCK.md](docs/DOZDOCK.md).

---

## Requirements

- **Device:** iPhone or iPad running **iOS / iPadOS 26+**
- **Installation:** Sideloaded (unsigned IPA signed with your own Apple ID or certificate)
- **JIT:** Required to execute translated x86-64 code (via Windoz's built-in JIT helper, StikDebug/LocalDevVPN, or LiveContainer's Launch with JIT)
- **Memory:** Increased Memory Limit entitlement recommended for larger PC games

---

## Installing the IPA

Pre-built unsigned IPAs are built automatically on GitHub's macOS Actions runners and published to **[Releases](../../releases)** when `main` passes CI (you can also grab the `windoz-unsigned-ipa` artifact from any green **Build windoz IPA** run in the **[Actions](../../actions)** tab).

Sign and install `windoz.ipa` using any standard sideloading tool:

- **Sideloadly** (Windows/macOS, USB)
- **SideStore** or **AltStore** (on-device 7-day auto-refresh)
- **LiveContainer** (runs Windoz inside LiveContainer without re-signing separately)

See [docs/SIDELOADING.md](docs/SIDELOADING.md) for step-by-step setup and JIT instructions.

---

## Building from Source

windoz does **not** require a local Mac to produce an IPA — the repository ships GitHub Actions workflows that build on GitHub-hosted Apple Silicon macOS runners (`xcode-27`):

- **[`.github/workflows/build-ipa.yml`](.github/workflows/build-ipa.yml)** — checks out `windoz` with recursive submodules (`madeira` and its forks), builds/restores LLVM for iOS, fetches `llvm-mingw` and VC++ x64 runtimes, builds `rppairing`, Wine, wineserver, FEX-Emu, DXMT, D3D12, stub DLLs, and Doz Dock, builds `Windoz.app` via XcodeGen, packages `windoz.ipa`, and validates it with [`scripts/check-ipa.py`](scripts/check-ipa.py).
- **[`.github/workflows/typecheck.yml`](.github/workflows/typecheck.yml)** — fast Swift type-check, host-side Epic protocol tests, and XcodeGen `project.yml` validation on `ci-*` branches.
- **[`.github/workflows/release-ipa.yml`](.github/workflows/release-ipa.yml)** — automatically publishes every passing `main` IPA build as a GitHub Release tagged `v<version>`.

### Local build on macOS (Apple Silicon)

```sh
git clone --recursive https://github.com/MiliFRR/windoz.git
cd windoz
brew install cmake ninja meson bison sevenzip ccache xcodegen rustup
rustup target add aarch64-apple-ios

./scripts/generate-entitlements.sh --check
./scripts/build-llvm.sh
./scripts/fetch-llvm-mingw.sh
./scripts/fetch-vcruntime.sh
./build/rppairing-ios/build.sh
./scripts/build-runtime.sh
./scripts/build-windoz-app.sh
./scripts/assemble-ipa.sh
python3 scripts/check-ipa.py windoz.ipa --require "$(python3 scripts/read-version.py version)"
```

---

## Repository Layout

```text
app-windoz/   SwiftUI iOS/iPadOS app, stores, engine wrappers, JITHelper, XcodeGen spec
madeira/      Pinned upstream Madeira submodule (Wine, FEX-Emu, DXMT, D3D12, bridges)
build/        On-device pairing crate (rppairing-ios)
scripts/      LLVM, runtime chain, XcodeGen, IPA packaging, and verification scripts
overlay/      Bundle identifier / build overlay config
docs/         Engine notes, sideloading guide, Doz Dock, changelog, and roadmap
tests/        Host-side protocol tests
```

---

## Current Limitations

- **64-bit Windows executables only** — 32-bit (WoW64) games and 32-bit launcher installers are not yet supported.
- **One game session per app run** — Wine's in-process service thread holds state for the first session; relaunch the app before starting a second game.
- **Anti-cheat** — Kernel-level anti-cheat games cannot run under this compatibility layer.
- **Unsigned CI builds** — You must sign `windoz.ipa` yourself when sideloading.

---

## Documentation

- [Sideloading & JIT Guide](docs/SIDELOADING.md)
- [Engine Architecture & Launch Variables](docs/ENGINE.md)
- [Doz Dock Notes](docs/DOZDOCK.md)
- [Changelog](docs/CHANGES.md)
- [Roadmap](docs/ROADMAP.md)

---

## License & Attribution

windoz is licensed under the **GNU General Public License v3.0 or later** ([`LICENSE`](LICENSE)), with the **Madeira Converter Exception** ([`LICENSE-EXCEPTION.md`](LICENSE-EXCEPTION.md)) granting GPL-3.0 section 7 permission to link against Apple's Metal Shader Converter and system frameworks.

- Forked from **[Madeira](https://github.com/willfaust/Madeira)** by Will Faust and contributors.
- Upstream Wine in the `madeira/wine` fork remains **LGPL-2.1-or-later**.
- Third-party dependencies (FEX-Emu, DXMT, LLVM, FreeType, GnuTLS, FFmpeg, StikJIT, and others) retain their respective upstream licenses; see the in-app **Settings → Licenses** screen for full notices.

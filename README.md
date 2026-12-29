# 🎮 ProtonLess Steam — Launcher Edition v0.1.0

### A new way to experience Windows gaming on Mac.

Introducing **ProtonLess Steam — Launcher Edition**, an experimental macOS gaming compatibility application featuring a completely redesigned interface inspired by modern gaming platforms.

Built around Steam Play integration and CrossOver compatibility, Launcher Edition delivers a fresh experience for managing Windows games on Apple Silicon Macs.

This isn't just a new colour scheme. It's an entirely different launcher experience built on an existing open-source compatibility foundation.

## ✨ What's New?

### 🎨 Completely Redesigned Interface

- **New Launcher Dashboard** — An immersive home screen with quick access to essential tools.
- **Right-Side Navigation** — A distinctive navigation system replacing the traditional sidebar layout.
- **Game Library Gallery** — Browse and manage game prefixes through modern cards.
- **Fresh Visual Identity** — Graphite backgrounds, coral accents, custom buttons and original iconography.

### 🎮 Steam Play Integration

- Install and configure Steam Play compatibility components.
- Set up patched CrossOver runners and compatibility tools.
- Manage Steam integration, updates and repairs.
- Fetch required Valve components.

### 🕹️ Game Management

- Discover existing Steam Play prefixes.
- Launch Windows executables (`.exe`) within selected prefixes.
- Access Wine utilities and game folders.
- Rebuild or remove prefixes.

### 🍷 CrossOver Trial & Licence Status

- Detect an active official 14-day CrossOver free trial and show the remaining days.
- Recognise supported activated installations.
- Open the Setup Center to inspect activation status and manage Steam Play compatibility.
- **No trial reset, licence bypass, or unlimited free use.** CrossOver requires valid eligibility or a purchased licence after its trial expires.

### ⚙️ Advanced Setup Center

The **Storage** section lets you choose where ProtonLess Steam keeps its support data.
Select a parent folder and the app creates a `notproton` folder inside it. Quit Steam
and any games or Wine tools before moving. The app copies and verifies the data, then
keeps a symbolic link at the usual support path so Steam and existing tools can find it.
Keep the selected drive connected while using ProtonLess Steam. When moving from an
existing symbolic link, the previous target is retained for the user to review.

- Detailed compatibility diagnostics.
- CrossOver installation and licence-status detection, including official trial status.
- Steam repair and maintenance tools.
- Controller permission management.
- Steam client update controls.
- Safety confirmations for destructive operations.

## 🍎 System Requirements

- **Platform:** macOS 26.0 or later
- **Architecture:** Apple Silicon (ARM64)
- **Dependencies:** Steam and a compatible CrossOver installation for relevant functionality

## 📥 Installation

1. Download `ProtonLess-Steam.zip` from the release assets.
2. Extract the archive.
3. Move `ProtonLess Steam.app` to your Applications folder.
4. Launch the application and open **SETUP** to configure your environment.

**Note:** GitHub builds are ad-hoc signed and not Apple-notarized. macOS may require additional approval before opening the application.

## ⚠️ Experimental Release

This is an early public preview.

Although automated builds and tests have passed for the release candidate, individual game compatibility, performance and stability may vary. Not every Windows game is expected to work.

Please report bugs, crashes and feature requests through GitHub Issues.

## ❤️ Credits & Open Source

ProtonLess Steam — Launcher Edition introduces an original interface and visual identity while retaining compatibility code derived from **NotProton.**

The original open-source licences, notices and third-party attributions remain applicable.

This project is independent and is not affiliated with Valve, Steam, CodeWeavers or Epic Games.

---

**ProtonLess Steam — Your games. No boundaries. 🚀**

*Built for the Mac gaming community.*

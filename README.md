# AppLanes

Per-application network routing for Windows 10/11. Assign specific network adapters (Ethernet, Wi-Fi, USB tethering/RNDIS, VPN, virtual) to individual apps for both TCP and UDP traffic.

> **Status:** MVP complete (Phases 0–5).

## Features
- Live network adapter detection (status, IPv4/IPv6, gateway, link speed, stable ID matching).
- Per-app routing rules (`.exe` path -> adapter), surviving reboots and adapter reconnects.
- Per-rule fallback behavior when an assigned adapter goes down (default route or block).
- Optional child-process rule inheritance (e.g., game launchers).
- Live per-app upload/download traffic view and active adapter indicator.
- System tray, start with Windows, one-click enable/disable, and panic reset.
- Light/Dark Fluent UI (English first; FR/AR planned).

## Requirements
- Windows 10 or Windows 11 (x64)
- [.NET 10 SDK](https://dotnet.microsoft.com/) (to build from source)
- Administrator privileges for the routing service

## Build, Test & Package
```powershell
dotnet build NetLanes.slnx -c Release
dotnet test NetLanes.slnx -c Release
powershell -ExecutionPolicy Bypass -File installer\publish.ps1
```
If [Inno Setup 6](https://jrsoftware.org/isinfo.php) is installed, `publish.ps1` also compiles `installer\NetLanes.iss` into `dist\AppLanes-Setup-0.1.0.exe`.

## Workflow & Releases
- **Branches & PRs:** Work on feature/fix branches (`feat/...`, `fix/...`) and open a Pull Request to `main`. GitHub Actions (`.github/workflows/ci.yml`) runs formatting, build, and tests on every PR.
- **Releases:** Tagging `main` with `vX.Y.Z` (`git tag v0.1.0 && git push origin v0.1.0`) builds `AppLanes-Setup-X.Y.Z.exe` and publishes a GitHub Release automatically.

## Legal & Anti-Cheat Notice
NetLanes uses **WinDivert 2.2.2** (`WinDivert64.sys`, LGPL-3). While NetLanes does not perform DLL injection or API hooking, some kernel anti-cheat systems may flag WinDivert. Use with online games at your own risk.

## License
GPL-3.0 (compatible with WinDivert's LGPL-3.0).

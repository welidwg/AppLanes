Read AGENT_RULES.md first.

# Progress

## Project summary
**AppLanes** (formerly NetLanes) — Windows 10/11 app that assigns a network adapter to each application (per-app routing, TCP+UDP). A privileged service (`NetLanes.Service`) does the routing via WinDivert. The WPF UI (`NetLanes.App`) talks to it over a named pipe.

## Decisions made
- Proxy-based routing rejected (no UDP/game support).
- WFP callout driver rejected: no EV cert / signing budget, no test-signing mode.
- Routing engine: WinDivert 2.2.2 (pre-signed driver, LGPL-3). Approved 2026-12-15.
- License: GPL-3. Approved.
- Rules: per exe + optional "apply to child processes".
- IPv6 of routed apps is blocked (falls back to IPv4).
- DNS stays on the system default adapter (MVP).
- Distribution: classic installer (Inno Setup) on GitHub Releases, no auto-update in MVP.
- Stack (approved): C#/.NET 10 everywhere. Windows Service (LocalSystem) + WPF UI (WPF-UI, H.NotifyIcon), named-pipe JSON IPC with ACL + validation, JSON storage in `%ProgramData%\NetLanes\`, adapters matched by interface GUID (MAC/description fallback), ETW for processes/traffic, WinDivert drop for block fallback (no persistent system changes), xUnit + analyzers (warnings as errors), Inno Setup installer.
- Branding: **AppLanes** (renamed from NetLanes to avoid conflict with `netlane.cloud`) + **Lanes** logo (`assets/branding/netlanes-logo-dark.png`, `netlanes-logo-light.png`, `netlanes.ico`). Verified with **EA FC (`FC27.exe`)**, **Valorant (Practice Range, Riot Vanguard)**, **Brave**, and **Steam**.

## Architecture
Projects: `NetLanes.Core` (models, rule matching, fallback, no Win32), `NetLanes.Engine` (WinDivert NAT, Phase 2), `NetLanes.Service` (Windows Service, IPC server, watchers), `NetLanes.App` (WPF UI, Phase 3), `NetLanes.Tests` (xUnit).
See `ARCHITECTURE.md` and `AGENT_RULES.md`.

## Done
- Phase 0: bind premise test, WinDivert PoC (`spike/`), and EA FC (`FC27.exe`) smoke test (no anti-cheat warning, p50 38 µs out / 26 µs in).
- Docs & rules: `README.md`, `ARCHITECTURE.md`, `AGENT_RULES.md`.
- Branding assets: `assets/branding/netlanes-logo-dark.png` and `netlanes-logo-light.png` (1024×1024).
- Phase 1: Adapter detection (`NetLanes.Core` + `NetLanes.Service` + 17 xUnit tests passing, 0 warnings/errors). Live snapshot + `AdapterMonitor` change events verified on multi-adapter hardware.
- Phase 2: Routing engine & service (`NetLanes.Engine` with WinDivert 2.2.2, `RuleEvaluator`, `PipeIpcServer` with ACLs & `IpcValidator`, `NetLanesWorker` Windows Service host + panic reset). 25/25 xUnit tests passing, 0 warnings/errors. Verified live with `FC27.exe` (10,159 out / 17,410 in packets routed cleanly).
- Phase 3: WPF UI & rules management (`NetLanes.App` with WPF-UI 4.0.3, Light/Dark theme, `PipeIpcClient`, running & installed app discovery, live adapters tab, rule management, i18n-ready `Strings.resx`). 0 warnings/errors, 25/25 tests passing.
- Phase 4: Persistence, auto-apply, tray & startup (`ConfigStore` atomic JSON in `%ProgramData%\NetLanes\config.json`, `GetRules` IPC, `H.NotifyIcon.Wpf` system tray with Open/Toggle/Panic Reset/Exit, `--minimized` startup, `StartupService` HKCU Run key). 27/27 xUnit tests passing, 0 warnings/errors.
- Phase 5: Live traffic monitor + installer + polish (`GetTraffic` IPC & `RoutingEngine.SampleTraffic`, **Live Traffic** tab in `NetLanes.App`, `installer/NetLanes.iss` + `installer/publish.ps1` with clean service/driver uninstall, `README.md` updated). 0 warnings/errors, 27/27 tests passing.
- Post-MVP polish: Single-screen dashboard UI (live adapter cards with throughput + latency ms + 1-click Check Public IP + Mobile/Metered Data Cap progress bar & auto-fallback + No-Internet health check, segmented one-click lane pills per app, auto-detected Games preset filter across Steam/EA/Riot/Epic, live "Active now" 1-click app suggestions, rich tray tooltip, settings popover with Theme/EN-FR-AR/Startup/Export-Import), NAT 5-minute TTL cleanup & DHCP port exclusion in `RoutingEngine`, and Inno Setup 6.7.3 installer compiled to `dist\NetLanes-Setup-0.1.0.exe`. 30/30 tests passing.

## In progress
- None (MVP + installer complete).

## Next
- Landing page / GitHub release (deferred per user request).

## Known issues
- WinDivert 2.2.2 driver is signed by a third party (Chinese company). Anti-cheat/trust risk; retest EA FC every phase.
- Existing `Netlane` app name conflict (flagged to user).
- `Microsoft IP-HTTPS` and `Teredo` pseudo-interfaces still appear in `--list-adapters` because Windows localizes or varies their interface names/descriptions; can be filtered further if needed in UI.

## Notes for other agents
- `spike/` is throwaway PoC code. Do not reference or ship it.
- Build & test: `dotnet build NetLanes.slnx -c Release && dotnet test NetLanes.slnx -c Release --no-build`.

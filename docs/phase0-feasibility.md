# Phase 0 – Feasibility spike (per-process adapter routing)

## Test machine
| Adapter | Type | IPv4 | Gateway | Metric |
|---|---|---|---|---|
| Ethernet | Realtek GbE (router) | 192.168.1.173 | 192.168.1.1 | 25 |
| Ethernet 2 | Samsung RNDIS (USB tethering) | 10.226.114.231 | 10.226.114.84 | 25 |

Windows build 10.0.26300, x64.

## Step 1 – Premise test (done, no admin, no driver)
`spike/bind_premise_test.py`: binds a socket to each adapter's local IP and checks public IP + RTT (TCP: ipify, UDP: STUN).

| Source | TCP public IP | UDP public IP | TCP RTT median/min | UDP RTT median/min |
|---|---|---|---|---|
| default route | 197.6.75.101 | 197.6.75.101 | 261 / 168 ms | 345 / 176 ms |
| Ethernet | **197.7.36.248** | timed out | 949 / 512 ms | – |
| Ethernet 2 (mobile) | **197.6.75.101** | 197.6.75.101 | 138 / 60 ms | 100 / 64 ms |

**Result:** a socket bound to an adapter IP egresses via that adapter and replies come back on it (strong-host model). TCP and UDP both work, with no extra per-packet cost. This is the mechanism a WFP bind/connect-redirect driver applies to each process.
Side findings: the default route currently goes through the phone. UDP to STUN timed out via Ethernet (router/ISP filtering or congestion) and should be rechecked.

## Comparison
| | **WFP callout driver** (ALE bind/connect redirect) | **WinDivert** (user-mode packet NAT) | **Proxy** (SOCKS/transparent) |
|---|---|---|---|
| How | Kernel callout rewrites the socket's local IP to the target adapter IP at bind/connect, per process | Capture outbound packets of the app, rewrite src IP + interface, reinject. Reverse-NAT replies | App connects via local proxy, which binds outbound to the adapter |
| TCP / UDP | Yes / Yes | Yes / Yes | TCP yes. UDP only if the app speaks SOCKS5-UDP (games don't) |
| Return path | Native (socket really owns adapter IP) | Via NAT table (our code) | Native from proxy |
| Per-packet overhead | **None** (per-connection decision only) | Kernel↔user round-trip per packet, estimated ~10–50 µs + CPU (not measured yet) | TCP termination + copy; worst |
| PID attribution | Exact (ALE gives process) | Indirect: SOCKET layer events + port tables, with a race on the first packet | Only for apps that support proxies |
| Driver signing | **Own driver**: EV cert (~$300–600/yr) + Microsoft attestation signing (Partner Center). Dev needs test-signing mode | Pre-signed driver shipped by WinDivert. No cost | None |
| License | Ours. Mullvad's `win-split-tunnel` (GPL-3) is a reference implementation | LGPL-3 / GPL-2 dual: OK to ship DLL+SYS unmodified with closed app (include license) | n/a |
| Anti-cheat risk | Low–medium (same technique as VPN split tunneling: Mullvad, NordVPN…) | **Medium–high**: WinDivert is widely used by lag-switch/cheat tools, and some anti-cheats are reported to flag it. EA Javelin (EA FC) behavior is unknown and must be tested | Low, but doesn't work for games |
| Effort / risk | High (kernel C, BSOD risk if buggy) | Medium | Low but fails requirements |

## Shared limitations (all methods)
- **Launchers/child processes**: EA app → game exe. Rules must target the real game exe (or inherit to children).
- **DNS** is resolved by the system DNS service through the default adapter, not the app's adapter. Usually harmless, but CDN geolocation can differ.
- **IPv6**: if the target adapter has no IPv6, the app's IPv6 must be blocked to avoid leaking through another adapter.
- Already-open connections aren't moved when a rule changes. The app must reconnect.
- Fallback "block" + kill-switch can use **user-mode WFP filters** (no driver) with both methods.
- Proxy approach **rejected**: games ignore proxies and UDP isn't covered.

## Recommendation
**WFP callout driver** for production: no ping overhead, native return path, exact per-process matching, lowest anti-cheat exposure, no third-party driver.
Cost: EV cert + attestation signing before real-game testing (anti-cheats refuse to run in test-signing mode).

If no signing budget: **WinDivert**, accepting per-packet overhead and anti-cheat risk.

## Pending (needs approval)
- PoC B (WFP driver): not pursued. The user declined test-signing mode and an EV cert.

## Step 2 – WinDivert PoC (done, 2026-12-15)
`spike/DivertPoc` (C#, WinDivert 2.2.2) + `spike/ProbeClient` (test app) + `spike/run_poc.ps1`. Raw output: `spike/results.txt`.

| Target | Run | TCP public IP (6 tries) | UDP public IP (6 tries) | TCP p50 | UDP p50 |
|---|---|---|---|---|---|
| Ethernet | native bind (reference) | 197.7.36.248 ×6 | 197.7.36.248 ×6 | 40.2 ms | 37.0 ms |
| Ethernet | **unbound app + PoC** | **197.7.36.248 ×6** | **197.7.36.248 ×6** | 33.9 ms | 38.1 ms |
| Ethernet 2 | unbound app + PoC | 197.6.75.101 ×6 | 197.6.75.101 ×6 | 43.3 ms | 43.9 ms |

- The OS default for the app was the phone. The PoC rewrote 188 outbound and 142 inbound packets, and the app went 100% via Ethernet over TCP and UDP. 30/30 RTT samples succeeded and there were no leaks.
- **Per-packet processing**: outbound p50 52 µs / p99 1.0 ms, inbound p50 67 µs / p99 216 µs. That is ≈0.12 ms added per round trip (median), well below network jitter (±10 ms here). The outbound p99 is caused by synchronous port-owner table lookups on the first packet of a flow, which can be optimized.
- When the OS already routed via the target adapter (Ethernet 2 run), nothing was rewritten and there was zero overhead.

### Production issues found
1. The PoC diverts **all** outbound TCP/UDP of the machine through user mode (non-target packets only pass through). The real engine must keep the filter narrow and the hot path allocation-free.
2. Owner lookup on the first packet must not block. Use SOCKET-layer events first and do table lookups off the hot path.
3. Equal-metric adapters: Windows spreads flows across both. Handled by the NAT, but the UI should show it.
4. The WinDivert 2.2.2 driver is signed by a third-party Chinese company (成都密思听科技有限公司) on behalf of the author. The signature is valid, but this is a trust and anti-cheat consideration.
5. Not covered yet: ICMP (ping from the app), IPv6 routing (currently dropped for target apps), MTU/MSS differences (VPN adapters), local-subnet destinations.

## Decision
WFP driver rejected (no signing budget, no test-signing). **WinDivert recommended** as the routing engine. The project will be open source (GPL-3 compatible with WinDivert's LGPL-3).

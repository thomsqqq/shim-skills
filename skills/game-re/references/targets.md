<!-- requires: primitives.md, engines.md, anticheat.md, rendering.md, loader.md -->
<!-- unlocks: direct target → stack lookup -->
<!-- expires_after: 2027-06 -->
# targets

Quick index: game → engine → AC → recommended stack.

## FPS competitive

| Game | Engine | AC | Rendering | Realistic external stack | Realistic internal stack |
|---|---|---|---|---|---|
| CS2 | Source 2 | VAC + optional FACEIT/ESEA | D3D11 | externe + kernel driver signé | manual map + VMT hook `Present` |
| Valorant | UE4 custom | Vanguard | D3D11 | DMA only | DMA only |
| Apex Legends | Source (Titanfall fork) | EAC | D3D11 | kernel driver + handle hijack | manual map + ExecuteCommandLists hook |
| Fortnite | UE5 | EAC + BattlEye (dual, competitive modes) | D3D12 | signed kernel driver | manual map + D3D12 hook, must survive both |
| R6 Siege | AnvilNext 2.0 | BattlEye | D3D11 | kernel driver | manual map |
| Call of Duty: Warzone / MW / BO6 (2025) | IW engine | Ricochet (kernel, active since Nov 2021) | D3D12 | DMA only | DMA only |
| Overwatch 2 | custom Blizzard | Warden + light kernel | D3D11 | kernel driver | manual map |
| PUBG | UE4 | BattlEye | D3D11 | kernel driver | manual map |
| Rust | Unity | EAC | D3D11 | kernel driver | manual map + IL2CPP walk |
| Escape from Tarkov | Unity | BattlEye | D3D11 | kernel driver | manual map + IL2CPP walk |
| Rainbow Six X / XDefiant | UE4 | BE / proprietary | D3D11 | kernel driver | manual map |

## MOBAs

| Game | Engine | AC | Rendering | Stack |
|---|---|---|---|---|
| League of Legends | custom | Vanguard (globally since Jan 2024) | D3D9 → D3D11 depending on build | DMA only |
| Teamfight Tactics | custom | Vanguard | D3D11 | DMA only |
| 2XKO | UE5 | Vanguard | D3D12 | DMA only |
| Dota 2 | Source 2 | VAC | D3D11 | externe + manual map |
| Smite | UE3/4 | EAC | D3D11 | kernel driver |
| Heroes of the Storm | custom | Warden | D3D11 | externe + VMT hook |

## MMOs

| Game | Engine | AC | Rendering | Stack |
|---|---|---|---|---|
| WoW | custom | Warden | D3D11/D3D12 | externe + manual map |
| FFXIV | Crystal Tools | proprietary | D3D11 | externe + manual map |
| Genshin Impact | Unity IL2CPP | mhyProt | D3D11 | externe + handle hijack + Mono/IL2CPP walk |
| Lost Ark | UE3 | EAC | D3D11 | kernel driver |
| Black Desert | custom | XIGNCODE3 | D3D11 | unpack XIGNCODE + externe |
| New World | Lumberyard | EAC | D3D11 | kernel driver |

## Survival / sandbox

| Game | Engine | AC | Rendering | Stack |
|---|---|---|---|---|
| ARK Survival | UE4 | BattlEye | D3D11 | kernel driver |
| DayZ | Enfusion | BattlEye | D3D11 | kernel driver |
| Valheim | Unity | none (singleplayer), VAC-ish server mods multi | D3D11 | externe only |
| Palworld | UE5 | none (basic multiplayer) | D3D11 | externe + manual map |
| Minecraft Java | LWJGL | none / Vanilla Anti-Cheat | OpenGL | native agent via `-javaagent` or OpenGL wglSwapBuffers hook |
| Minecraft Bedrock | custom |  -  | D3D11/UWP | externe (UWP needs AUMID handle) |

## Single-player / offline

Anything without netcode: externe RPM suffit, aucun AC. Focus sur `re-primitives` + `re-engines`.

## Mobile

| Game | Platform | Stack |
|---|---|---|
| Call of Duty Mobile | iOS/Android, Unity IL2CPP | Frida + IL2CPP dumper |
| PUBG Mobile | iOS/Android, UE4 | Frida + UE SDK dump; GameGuard on Android complicates |
| Genshin Impact Mobile | iOS/Android, Unity IL2CPP | Frida (jailbreak/root) + mhyProt bypass per platform |
| Among Us Mobile | Unity IL2CPP | Frida |

## Console (homebrew/CFW)

| Platform | Entry |
|---|---|
| Switch | Atmosphere CFW (RCM exploit on old units, Mariko needs modchip) |
| PS4 ≤ 11.00 | WebKit → kernel chain |
| PS5 ≤ 5.50 | WebKit (IPv6) → kernel umtx |
| Xbox | dev-mode only (retail), full access needs devkit |

## Decision helper

1. Named target? → look up row.
2. Engine column → `re-engines` subsection.
3. AC column → `re-anticheat` detect/bypass pairing.
4. Rendering column → `re-rendering` hook skeleton.
5. Stack column tells you whether externe RPM suffit, whether un kernel driver est nécessaire, ou si seul DMA passe.

Unknown target: open the executable in `pe-bear` or IDA, check imports  -  presence of `d3d12.dll`, `vulkan-1.dll`, `GameAssembly.dll`, `mono-2.0-bdwgc.dll`, `UnityPlayer.dll`, `EasyAntiCheat_x64.dll`, `BEDaisy.sys` tells you most of the row in 10 seconds.

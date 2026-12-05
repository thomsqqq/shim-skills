<!-- requires: primitives.md, kernel.md -->
<!-- unlocks: targeted bypass chains, undetected injection -->
<!-- expires_after: 2027-06 -->
# anticheat

Snapshot: Q4 2025 / early 2026. The ecosystem turns over in weeks for BYOVD; re-check before
committing a driver chain.

## EAC (Easy Anti-Cheat / Epic)

Components:
- `EasyAntiCheat.exe` user-mode service
- `EasyAntiCheat_EOS.sys` kernel driver (runtime, Epic Online Services variant)
- In-process module via EOS SDK integration

Detection:
- `ObRegisterCallbacks` on `PsProcessType`, `PsThreadType`  -  clears write/op/dup bits
- Walks `PsLoadedModuleList` (kernel) and PEB (user) every ~1s
- Hashes `.text` of game modules + its own
- Kernel-level thread enum via `PsLookupThreadByThreadId` sweep
- Scans for debug registers (DR0-DR3) set
- Checks `KdDebuggerEnabled` and `KUSER_SHARED_DATA.KdDebuggerEnabled`
- Pattern scans for VMT replacements on D3D11/12 swapchain
- Periodic encrypted heartbeat to Epic

Bypass approach (as of Q4 2025):
- Internal manual map works with current loaders (kdmapper forks, signed-driver chain).
- Plain externe `OpenProcess` requires kernel-side handle open or BYOVD.
- Hijack via trusted process handle: still viable on EOS runtime only; dedicated kernel
  driver variant blocks the trusted-process path too.

## BattlEye (BE)

Components:
- `BEService.exe` + `BEDaisy.sys` (kernel)

Detection:
- Kernel hooks on `NtOpenProcess`, `NtReadVirtualMemory`, `NtQuerySystemInformation`
- User-mode agent re-reads module list via multiple API paths and cross-checks
- Takes periodic encrypted screenshots
- HWID fingerprint very thorough
- Blocks Test Mode

Bypass approach: signed kernel driver mandatory, or DMA.

## Riot Vanguard

Components:
- `vgc.exe` user service
- `vgk.sys` boot-start kernel driver (loaded before Windows itself)

**Coverage (confirmed Q4 2025 / Q1 2026):**
- Valorant (since launch)
- League of Legends (globally since Jan 2024)
- Teamfight Tactics
- 2XKO

Enforcement:
- HVCI / VBS strongly recommended by Riot but not required on all titles
- Blocks Test Mode, blocks unsigned driver load even via most BYOVD (blacklist updated via
  Riot backend; newer than MS blocklist)
- Kernel memory scans for known cheat signatures
- `vgk.sys` loads before any userland code → cannot be unloaded while any Vanguard target
  is a risk

Bypass approach: DMA only in practice. Every software-side method has been patched within
weeks of release since 2023.

## Ricochet (Call of Duty)

Components:
- Kernel driver active since Nov 2021 on MW / Warzone
- Still active across BO6 and Warzone 2025

Detection:
- Kernel hooks, screenshot telemetry, thread enum, driver signature check

Bypass approach: DMA only reliably; firmware-spoofed PCIe cards.

## FACEIT AC / Minerva

Components:
- Kernel-mode since late 2023 (rebranded Minerva)

Detection:
- Classic user-mode vectors (module, thread, handle)
- Timing anomalies on memory-mapped IO regions
- PCIe BAR audits for firmware non-standard shape
- `GetPhysicallyInstalledSystemMemory` vs iterated DIMM count mismatch

DMA status (Q4 2025): well-configured DMA (Captain DMA / Screamer R04 + fuser + firmware
VID/PID spoofing) still bypasses. Default PCILeech firmware without spoofing gets flagged.

## nProtect GameGuard / XignCode3

Components:
- `GameGuard.des` (packed driver), rotates per game (BlackCipher, XTrap sometimes bundled)

Detection:
- VM-packed binary, anti-debug (`IsDebuggerPresent`, `NtQueryInformationProcess(ProcessDebugPort)`,
  `CheckRemoteDebuggerPresent`, hardware breakpoint scan)
- Hooks `NtReadVirtualMemory` + `NtWriteVirtualMemory`
- HWID
- Periodic repack: unpack helper breaks on each game patch

Bypass approach: unpack, patch the anti-debug checks, then externe survives.

## VAC (Valve Anti-Cheat)

Components:
- `steamservice.exe` runs `vac3.dll` module
- No permanent kernel driver

Detection:
- Signature scan on injected modules and their code
- MD5 against whitelist of game modules
- Delayed ban waves

Bypass approach:
- Externe RPM: invisible to VAC.
- Internal: avoid known cheat signatures; manual map fine; no pre-compiled leaked DLLs.

## Fortnite stack

Dual-stack in competitive modes: EAC + BattlEye. Same bypass requirements as each
independently; cheat must survive both scans.

## Hyperion / Byfron (Roblox)

- Shipped Windows client April 2023
- **User-mode only, not ring-0**  -  VM-protected, anti-debug, anti-unpacking
- Delayed ban waves (telemetry-driven)
- Mac/iOS/Android unaffected by Hyperion
- Current executors (Xeno, Solara, Wave, Velocity  -  see `mcp.md`) wait for Hyperion init
  to stabilise, then attach Luau VM bridges
- Kernel approaches (DKOM, BYOVD) exist but overkill for user-mode AC

## BYOVD  -  Microsoft Vulnerable Driver Blocklist

**Status Q4 2025 (Win11 24H2 / 25H2):**

- On by default since Win11 24H2 GA (Oct 2024), independent of HVCI.
- Updates ~2x per year via servicing; `CI.dll` cache refresh on reboot.
- Previously enforced only when HVCI was on; now enforced broadly.

**Classic candidates confirmed blocked:**
`RTCore64.sys`, `iqvw64e.sys`, `DBUtil_2_3.sys`, `gdrv.sys`, `Capcom.sys`, `PhyMem.sys`,
`atillk64.sys`, `procexp152.sys`.

**2024-2025 additions include:**
- Several ASUS / ASMedia utility drivers
- More AMD / Intel OEM utility drivers
- `ene.sys` variants
- `zamguard64.sys` (Zemana AMP)
- `kprocesshacker.sys` / `SystemInformer` driver
- Various drivers catalogued on loldrivers.io after disclosure

**Rotation rhythm:** researchers burn through less-known signed drivers in weeks. Current
LOLDrivers catalogue is the live source; MS blocklist lags by months. Fresh-CVE drivers
work until MS pushes the next servicing.

## Win11 24H2 defaults (new clean install)

| Setting | Default on fresh 24H2 clean install |
|---|---|
| VBS | on when HW meets reqs (TPM 2.0 + VT-x / AMD-V + MBEC) |
| HVCI / Memory Integrity | on |
| Smart App Control | on, in "evaluation"; can't be re-enabled without reinstall once off |
| Driver Blocklist | on regardless of HVCI |

Upgrades from 23H2 generally inherit prior state; many systems come up with HVCI off post-upgrade.

## DMA counter-measures

- Timing anomalies on MMIO regions
- PCIe enumeration mismatch (`GetPhysicallyInstalledSystemMemory` vs iterated DIMMs)
- BAR space audit for firmware non-standard

Mitigation: firmware spoofing (VID/PID of legitimate card, DSDT entries, BAR size matching).

## Timing / heartbeat survival

Never:
- Suspend AC threads
- Hook its own syscalls
- Block its network packets
- Crash its process (watchdog reboots the game)

An AC without heartbeat kicks after 30-120s depending on implementation.

## HWID spoofing checklist

```
SMBIOS serial       → kernel driver patches SMBIOS table at boot
Disk VSN            → fsutil setvolumeinfo / volume rename
MAC                 → HKLM\SYSTEM\...\{adapter GUID}\NetworkAddress
Volume GUID         → mountvol / registry rewrite
Windows install GUID→ HKLM\SOFTWARE\Microsoft\Cryptography\MachineGuid
TPM EK              → hard; usually accept new HWID on fresh TPM
EFI vars            → kernel driver, SetFirmwareEnvironmentVariable
CPU brand string    → MSR patch (BYOVD only)
GPU PCI strings     → registry under Enum\PCI
Monitor EDID        → driver patch
Install date        → registry
BIOS UUID           → kernel driver or BIOS flash
```

Any spoofer that leaves one untouched gets re-linked on the next heartbeat.

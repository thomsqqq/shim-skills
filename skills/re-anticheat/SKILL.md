---
name: re-anticheat
description: Anti-cheat internals and bypass surface  -  EAC (Easy Anti-Cheat / Epic), BattlEye (BE), Riot Vanguard, nProtect GameGuard, XignCode3, VAC, FACEIT, ESEA. Detection vectors (handle scan, thread enumeration, DLL walk, integrity hash, heartbeat, HWID fingerprint), bypass layers (handle hijack, unsigned loader via BYOVD, kernel read-only, spoofing). Load when the question names an anti-cheat or asks how a specific game detects external tooling.
---

# re-anticheat

Rules from shim-persona apply. See `skills/game-re/references/anticheat.md`.

## Detection vector table (quick index)

| AC | Mode | Main vectors | Weak surface |
|---|---|---|---|
| VAC (Valve) | user-mode | signature scan on loaded modules, module md5 against CSGO/CS2 whitelist | externe RPM invisible; detect on injected DLL |
| EAC runtime | user-mode service + kernel driver | thread enum, handle scan (`PROCESS_VM_*` bits), module walk, pattern scan, integrity hash of game modules, heartbeat to Epic backend | externe lecture seule survit; write/inject detect vite |
| BattlEye | user-mode agent + kernel driver | hooking ntdll via driver, callback on open/read, module scan, HWID fingerprint, telemetry | kernel driver obligatoire pour toute écriture propre |
| Vanguard (Riot) | kernel driver permanent, HVCI, VBS | all of above + boot driver, blocks unsigned driver load, measured boot | demande BYOVD + unsigned loader avant tout |
| nProtect GameGuard | user-mode + VM-packed | syscall hooks, anti-debug, VM check, HWID, periodic repack | unpack avant RE; kernel read possible |
| XignCode3 | user-mode | module scan, string scan, VirtualQuery over game memory | lecture externe survit; map manuel + tick-skip |
| FACEIT AC | user-mode + light kernel | screenshots, module scan, DMA detect via timings | externe en DMA board (pas Windows) |
| ESEA | user-mode | similar to FACEIT, légère | externe survit |

## Bypass layers

- **L0  -  externe RPM read-only**: le moins détecté. `OpenProcess(PROCESS_VM_READ | PROCESS_QUERY_INFORMATION)` → EAC/BE clearent ces bits via `ObRegisterCallbacks`, donc tu passes par un driver signé pour ouvrir le handle.
- **L1  -  handle hijack**: ouvrir un handle à un process système légitime (lsass.exe, csrss.exe) qui a déjà un handle sur le jeu, `NtDuplicateObject` pour extraire. Marche sur EAC user-mode seul; kernel driver AC le voit via callback.
- **L2  -  DLL injecté**: `LdrLoadDll` / `LoadLibraryA`  -  detect quasi immédiat par walk de PEB/`InLoadOrderModuleList`.
- **L3  -  manual map**: la DLL n'apparaît dans aucune liste (pas de `LDR_DATA_TABLE_ENTRY`), sections copiées main-à-main, relocs résolues, imports résolus, `DllMain` appelé à la main. Voir `re-loader`. Battue par scan de pages exécutables non-image (`MEM_PRIVATE` + `PAGE_EXECUTE_*`).
- **L4  -  kernel signed**: driver signé WHQL, lecture via `MmCopyMemory`, write via `KeStackAttachProcess` + `RtlCopyMemory`. Pas de user-mode handle. Vanguard-level blocs via HVCI sur appels non autorisés à l'intérieur du kernel.
- **L5  -  BYOVD**: Bring Your Own Vulnerable Driver. Charger un driver WHQL signé qui expose une primitive write-what-where, s'en servir pour mapper son propre driver non signé. Voir `re-loader`. Vanguard blacklist la plupart des drivers connus (`DBK64`, `RTCore64`, `Capcom.sys`).
- **L6  -  DMA**: PCIe card (Squirrel, Screamer) + firmware, lit la RAM du target sans toucher OS. Invisible à tout AC software. Détection possible via timing (FACEIT AC).

## Detection vector detail

### Handle scan

```cpp
// AC side, in driver:
ObRegisterCallbacks(&reg);  // pre-op on PsProcessType
// Pre-callback masks out PROCESS_VM_READ/WRITE/OP/DUP from CreateHandleInformation.OriginalDesiredAccess
```

Bypass: open via another trusted process's existing handle (hijack), or kernel-side read with no user-mode handle.

### Thread enumeration

```cpp
// AC side:
NtQuerySystemInformation(SystemProcessInformation, ...);
// walks every thread's StartAddress; compares against known game module ranges
```

Bypass: inject via `NtCreateThreadEx` with `THREAD_CREATE_FLAGS_HIDE_FROM_DEBUGGER`, start thread inside a legit module (`RtlUserThreadStart` + ROP). Or hijack an existing game thread with `SetThreadContext` on a syscall return.

### Module walk

```cpp
// AC side:
// PEB->Ldr->InLoadOrderModuleList, InMemoryOrderModuleList, InInitializationOrderModuleList
// All three unlinked = still visible via VirtualQuery on every address range
```

Bypass: manual map + wipe PE header (`IMAGE_DOS_HEADER` → zero out the first page after relocs), or allocate with `NtAllocateVirtualMemory` + `MEM_MAPPED` from a fake section object.

### Integrity hash

```cpp
// AC hashes .text of game modules at load + periodic
// Also hashes some AC modules themselves
```

Bypass: don't patch game `.text` in place. Use VMT hooks (overwrite pointer, original bytes untouched), EAT/IAT swap, or breakpoint-based hooks (DR0-3 debug registers  -  careful: AC can read them).

### Heartbeat / backend

```cpp
// EAC sends periodic encrypted packet to Epic; silence = kick after 30-120s
```

Bypass: let the heartbeat run normally. Never block the AC service, never suspend its threads.

### HWID fingerprint

Collected: SMBIOS serial, disk VSN, MAC, CPU, GPU, EFI vars, Windows install GUID.
Spoofers rotate: SMBIOS via driver, disk VSN via `fsutil`, MAC via registry, EFI vars via driver, install GUID via registry.

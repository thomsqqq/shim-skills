---
name: re-loader
description: DLL loaders  -  manual mapping (sections, relocs, imports, TLS, DllMain), PE header wipe, module list unlink, LdrLoadDll vs NtCreateThreadEx injection, BYOVD chains for unsigned kernel driver load, mapping from kernel. Load when the task is bringing code into a target process while avoiding module enumeration.
---

# re-loader

Rules from shim-persona apply. See `skills/game-re/references/loader.md`.

## Load paths, weakest to strongest

| Path | Visibility | Breaks against |
|---|---|---|
| `LoadLibraryA` | PEB module list, image on disk needed | any AC's module walk |
| `LdrLoadDll` | same | same |
| Manual map | not in any Ldr list, no disk open | VirtualQuery page scan looking for `MEM_PRIVATE` + `PAGE_EXECUTE_READ*` |
| Manual map + PE header wipe + reloc section unlink | no header signature, no `.reloc` artifact | heuristic entropy / telemetry on allocation shape |
| Map from kernel into target via `MmMapLockedPagesSpecifyCache` + `KeAttachProcess` | user-mode cannot enumerate the backing section | AC with its own kernel driver scanning page type |

## BYOVD outline

1. Load a WHQL-signed vulnerable driver (RTCore64, DBUtil, PhyMem, iqvw64e, Capcom) via `SCM` (`StartService`).
2. Use its exposed primitive (arbitrary MSR write, phys memory read/write, `MmMapIoSpace`) to:
   - Disable `g_CiOptions` (Driver Signature Enforcement bit on PatchGuard-aware systems: not reliable past 20H1, use CI callbacks disable instead).
   - Or map pages directly as `MEM_IMAGE` into kernel space and `IoAllocateDriverObjectExtension` your handler.
3. Your unsigned driver is now callable via a custom IOCTL.

Blocked by:
- Vanguard, EAC kernel: blacklist of known vulnerable drivers by hash/name.
- HVCI / VBS: code integrity enforced on vtables; many classic BYOVD tricks (MSR LSTAR swap) blocked.
- Microsoft Vulnerable Driver Blocklist (on by default Win11 22H2+): refuses to load the common ones.

Mitigations: use less common vulnerable drivers; stage the attack via a fresh CVE before it hits the blocklist; prefer physical memory access (`MmMapIoSpace`) which stays legal-looking.

See `references/loader.md` for full manual-mapper source.

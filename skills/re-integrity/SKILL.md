---
name: re-integrity
description: Runtime integrity  -  module enumeration via Toolhelp32, SHA-256 of .text section with BCrypt, inline hook detection (jmp rel32 0xE9, mov rax imm64, jmp [rip+disp]), VirtualQuery MEM_PRIVATE on expected MEM_IMAGE region. Load when the task is detecting tampering, verifying modules, or scanning for patches.
---

# re-integrity

Rules from shim-persona apply. See `skills/game-re/references/integrity.md`.

## When to load

- "detect hook", "verify integrity", "hash section"
- "module enumeration", "walk loaded dlls"
- "BCryptHashData", "SHA-256 of code section"
- "inline hook detection"

## Produces

Enumerator with `CreateToolhelp32Snapshot(TH32CS_SNAPMODULE)`; `BCryptOpenAlgorithmProvider(BCRYPT_SHA256_ALGORITHM)` hash of
baseline sections; prologue scan for `0xE9`, `0x48 0xB8`, `0xFF 0x25`; `VirtualQuery`
`MEM_PRIVATE` vs `MEM_IMAGE` comparison.

---
name: re-primitives
description: Windows RE primitives  -  ReadProcessMemory/WriteProcessMemory wrappers, OpenProcess access flags, handle hygiene, pid and module base enumeration, Toolhelp32 walks. Load when the task is a reader/writer, a dumper's low-level shell, or any snippet that needs RPM/WPM. Persona rules of shim-persona still apply.
---

# re-primitives

Rules from shim-persona apply. See `skills/game-re/references/primitives.md` for the full code set.
Load that file on demand, never preload.

## When to load

- "read a float at offset", "wrapper for RPM", "find pid by name"
- Any snippet whose core is a `ReadProcessMemory` / `WriteProcessMemory` call
- Handle lifetime: RAII struct over `HANDLE`

## Produces

A complete `.cpp` with `#include <Windows.h>`, templated `rd<T>()` / `wr<T>()`, a `ProcHandle`
RAII, `pid_by_name`, `mod_base`. Build line: `cl /std:c++20 /O2 file.cpp`.

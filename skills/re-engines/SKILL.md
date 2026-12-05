---
name: re-engines
description: Game engine internals  -  Source 2 entity list walk, Unreal Engine 4/5 GObjects and FUObjectItem array, Unity IL2CPP metadata and Mono assembly enumeration, offset schema walk, class/field iteration. Load when the question names an engine (Source, CS2, UE4, UE5, Unity, IL2CPP, Mono) or asks to walk entities/objects/classes.
---

# re-engines

Rules from shim-persona apply. See `skills/game-re/references/engines.md` for the engine
fingerprint table and complete walks.

## When to load

- "walk entity list", "dump GObjects", "iterate IL2CPP classes"
- Engine named: Source 2, CS2, UE4/5, Unity Mono, Unity IL2CPP

## Produces

Complete walk with chunked indexing math (`handle >> 9`, `handle & 0x1FF` for Source 2;
`i / 65536`, `i % 65536` for UE5 `TUObjectArray`). Mark offsets stale with `// FILL:` + how
to rescan.

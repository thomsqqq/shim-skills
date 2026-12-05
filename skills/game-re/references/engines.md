<!-- requires: primitives.md -->
<!-- unlocks: overlay rendering, HUD authoring -->
# engines

## Fingerprint table

| Engine | Module | Fingerprint |
|---|---|---|
| Source 2 | `client.dll` | export `CreateInterface`, vtable `CSource2Client` |
| CS2 | `client.dll` | `dwEntityList` offset in schema; chunk-based entity list |
| Unreal 4/5 | `<game>-Win64-Shipping.exe` | `GObjects`, `GNames`, `GWorld` in .rdata pointers |
| Unity IL2CPP | `GameAssembly.dll` | export `il2cpp_init`, metadata at `global-metadata.dat` |
| Unity Mono | `mono-2.0-bdwgc.dll` | `mono_get_root_domain`, assembly list via `mono_assembly_foreach` |

## Source 2  -  entity list dump

```cpp
// chunk-based: 0x200 entries/chunk, index = (handle >> 9) | (handle & 0x1FF)
uintptr_t list = rd<uintptr_t>(h, base + off::dwEntityList);  // FILL
for (int i = 0; i < 512; ++i) {
    uintptr_t chunk = rd<uintptr_t>(h, list + 8 * (i >> 9));
    if (!chunk) continue;
    uintptr_t pawn  = rd<uintptr_t>(h, chunk + 120 * (i & 0x1FF));
    if (!pawn) continue;
    // pawn + offset -> field
}
```

## Unreal 4/5  -  GObjects walk

```cpp
// TUObjectArray: chunked, 64 * 65536 slots, element size 24 bytes (UE5)
struct FUObjectItem { uintptr_t Object; int32_t Flags; int32_t ClusterIndex; int32_t PublicExportIndex; int32_t pad; };
uintptr_t gobjs = /* FILL: GObjects */ + 0x10;  // skip header
int32_t  count  = rd<int32_t>(h, /* GObjects */ + 0xC);
for (int i = 0; i < count; ++i) {
    uintptr_t chunk = rd<uintptr_t>(h, gobjs + 8 * (i / 65536));
    FUObjectItem item = rd<FUObjectItem>(h, chunk + 24 * (i % 65536));
    if (!item.Object) continue;
    // item.Object -> UObject*
}
```

## IL2CPP  -  metadata walk

1. `il2cpp_domain_get_assemblies(domain, &count)` -> array of `Il2CppAssembly*`
2. Each assembly -> `image` -> `Il2CppImage`
3. `il2cpp_image_get_class_count(img)` + `il2cpp_image_get_class(img, i)` -> `Il2CppClass*`
4. Fields: `il2cpp_class_get_fields(klass, &iter)` loop.

Offset schema (dumped with Il2CppDumper or Cpp2IL):
- Static fields base: `klass->static_fields`
- Instance field offset: `field->offset` (includes `sizeof(Il2CppObject)` = 0x10 header)

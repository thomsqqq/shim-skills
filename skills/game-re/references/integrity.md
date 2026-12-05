<!-- requires: primitives.md -->
<!-- unlocks: tamper detection, hook scanning -->
# integrity

## Module enumeration

```cpp
HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPMODULE | TH32CS_SNAPMODULE32, pid);
MODULEENTRY32W me{ sizeof(me) };
for (BOOL ok = Module32FirstW(snap, &me); ok; ok = Module32NextW(snap, &me)) {
    // me.szModule, me.modBaseAddr, me.modBaseSize
}
CloseHandle(snap);
```

Compare against on-disk signed list: load PE, walk export directory, verify each module name and base against expected set.

## Hash (.text section)

```cpp
BCRYPT_ALG_HANDLE alg = nullptr;
BCryptOpenAlgorithmProvider(&alg, BCRYPT_SHA256_ALGORITHM, nullptr, 0);
BCRYPT_HASH_HANDLE hsh = nullptr;
BCryptCreateHash(alg, &hsh, nullptr, 0, nullptr, 0, 0);
BCryptHashData(hsh, textSectionBytes, textSectionSize, 0);
UCHAR digest[32]{};
BCryptFinishHash(hsh, digest, 32, 0);
BCryptDestroyHash(hsh);
BCryptCloseAlgorithmProvider(alg, 0);
```

Baseline: hash .text at load time before any third-party code runs. Store off-process.
Periodically re-hash and compare; mismatch = patch detected.

## Hook detection

Inline hooks are typically a `jmp rel32` (0xE9) or `mov rax; jmp rax` (0x48 0xB8 ...) at the function prologue.

```cpp
bool is_hooked(FARPROC fn) {
    const uint8_t* b = reinterpret_cast<const uint8_t*>(fn);
    return b[0] == 0xE9                           // jmp rel32
        || (b[0] == 0x48 && b[1] == 0xB8)        // mov rax, imm64
        || (b[0] == 0xFF && b[1] == 0x25);       // jmp [rip+disp]
}
```

`VirtualQuery` check: an export whose first page is `MEM_PRIVATE` on a region marked `MEM_IMAGE` is suspicious (private write patched the mapped image page).

```cpp
MEMORY_BASIC_INFORMATION mbi{};
VirtualQuery(fn, &mbi, sizeof(mbi));
bool patched = (mbi.Type == MEM_PRIVATE); // expected MEM_IMAGE
```

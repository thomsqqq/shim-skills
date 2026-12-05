# ide

VS Code integration.

## Snippets

Copy `vscode/snippets/shim-stub.code-snippets` to `.vscode/` of your project or to the
user snippets directory (`%APPDATA%\Code\User\snippets\cpp.json` merged in).

- `shim-stub`  -  RE reader prologue (headers, RAII handle, `rd<T>`, `pid_by_name`, `mod_base`, `wmain`)
- `shim-w2s`  -  world-to-screen with `clipW < 0.01f` guard

## Tasks

Copy `vscode/tasks.json` to your project's `.vscode/tasks.json`.

- `shim: build current cpp (MSVC)`  -  invokes `cl /std:c++20 /O2`, matches persona Build line
- `shim: eval score (opus-4-7)`  -  runs the eval harness
- `shim: doctor`  -  persistence layer check
- `shim: rebuild persona`  -  regenerate the four surfaces from `persona/core.md`

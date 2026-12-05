---
description: Copy a shim-skills template into the current directory. Usage: /scaffold external-reader | overlay-d3d11 | kmdf-driver [dest]
---

Argument: `$ARGUMENTS`  -  one of:
- `external-reader`  -  RPM shell (pid-by-name, mod-base, templated `rd<T>`, `wmain`)
- `overlay-d3d11`  -  topmost WS_EX_TRANSPARENT window + D3D11 swapchain + resize path
- `kmdf-driver`  -  minimal kernel driver with one IOCTL (`IOCTL_READ_MEM`, METHOD_BUFFERED)

Optional second arg: destination directory. Defaults to the current working directory.

The reply:
1. Resolves the template path in `skills/game-re/templates/<name>/`.
2. Copies every file (preserving `build.bat`, `main.cpp`/`driver.c`, `CMakeLists.txt`) into the
   destination.
3. Returns one line listing what was copied, then the first `Build:` line of the template.

Invalid template name -> list the available ones on one line.

No preamble. `[SHIM]` on line 1. If no connected MCP covers copying files, emit a
2-command `powershell`/`bash` snippet the operator pastes to perform the copy.

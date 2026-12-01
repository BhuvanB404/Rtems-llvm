# RTEMS LLVM Toolchain (RSB)

Experimental work toward a reproducible, three-layer LLVM/Clang cross-toolchain for RTEMS 7 via the [RTEMS Source Builder (RSB)](https://gitlab.rtems.org/rtems/tools/rtems-source-builder), replacing the outdated `rtems-llvm-8.0.1.cfg` host-only recipe.

Tracking issue: [RTEMS GSoC Issue #56 - Add RSB for LLVM targeting RTEMS](https://gitlab.rtems.org/rtems/programs/gsoc/-/issues/56)

## Architecture

A standalone bare-metal / RTOS LLVM cross-toolchain is built in three layers:

1. **Layer 1 - Clang / LLD host tools:** `clang`, `clang++`, `ld.lld`, `llvm-ar`, `llvm-nm`, target-prefixed symlinks (e.g. `arm-rtems7-clang`, `riscv-rtems7-clang`), and driver `.cfg` files for a GCC-like workflow.
2. **Layer 2 - Newlib C library:** cross-compiled with Clang for the target sysroot while keeping host build tools native.
3. **Layer 3 - `compiler-rt` runtime builtins:** bare-metal `libclang_rt.builtins` replacing `libgcc`, built with sanitizers disabled.

## Current Status

- **ARM (`xilinx_zynq_a9_qemu` / `realview_pbx_a9_qemu`):** Manual PoC validated using Clang + `ld.lld` + Newlib + `libclang_rt.builtins-arm`. Built RTEMS `hello.exe` (ELF 32-bit ARM) and booted in `qemu-system-arm`.
- **RISC-V (`rv64imafdc_generic`):** Bring-up and RSB recipe integration (`rtems-llvm-riscv.bset`) in progress.

## Key Technical Issues Documented

### 1. Newlib cross-compilation variable separation
Autoconf's `--host` flag alone leaks cross-compiler settings into host-side helper tools (`gencat`, `colldef`). `CC`, `CC_FOR_TARGET`, and `CC_FOR_BUILD` must be explicitly separated (see [`scripts/configure-newlib.sh`](scripts/configure-newlib.sh)).

### 2. `compiler-rt` sanitizer assumptions on bare-metal RTEMS
`compiler-rt` enables sanitizers by default and fails with `SANITIZER_COMMON_SUPPORTED_OS` undefined because bare-metal RTEMS does not provide `mmap`, `sigaction`, or `/proc/self/maps`. Build builtins with `COMPILER_RT_BAREMETAL_BUILD=ON` and sanitizers disabled.

### 3. Newlib `stdatomic.h` header dependency
Newlib's `stdatomic.h` references `int_least8_t` and `uint_least8_t` without including `<inttypes.h>`. Immediate workaround: `-include inttypes.h`.

### 4. Waf linker flag propagation
RTEMS's `waf` build system has GCC-oriented linker logic that ignores `-fuse-ld=lld` during final executable linking. Explicit `LINKFLAGS` and `waf` adjustments are required to link cleanly with `ld.lld` against RTEMS `linkcmds` (see [`configs/arm-xilinx_zynq_a9_qemu.ini`](configs/arm-xilinx_zynq_a9_qemu.ini)).

## Repository Layout

- `configs/` - RTEMS `waf` `config.ini` files for LLVM/Clang BSP builds
- `scripts/` - Reference configure/build helper scripts for Newlib and toolchain bootstrap

## Verification Example (ARM QEMU PoC)

```sh
qemu-system-arm -M realview-pbx-a9 -m 256M \
  -nographic -serial mon:stdio -kernel hello.exe
```

```text
*** BEGIN OF TEST HELLO WORLD ***
*** TEST VERSION: 7.0.5a16f9dd505134421507cd493c28ffa665e97f48
*** TEST STATE: EXPECTED_PASS
*** TEST BUILD: RTEMS_POSIX_API
*** TEST TOOLS: 19.1.7 (LLVM)
Hello World FROM THE LLVM
*** END OF TEST HELLO WORLD ***
```

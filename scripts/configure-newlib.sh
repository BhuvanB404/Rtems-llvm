#!/usr/bin/env bash
set -euo pipefail

# Reference Newlib configure invocation for Clang cross-compilation targeting RTEMS.
# Separates CC (target library), CC_FOR_TARGET (installed target), and CC_FOR_BUILD (host helpers).

TARGET="${TARGET:-arm-rtems7}"
LLVM_INSTALL="${LLVM_INSTALL:?Set LLVM_INSTALL to your LLVM toolchain prefix}"
NEWLIB_SRC="${NEWLIB_SRC:-../newlib-cygwin}"
CC_FOR_BUILD="${CC_FOR_BUILD:-gcc}"

"${NEWLIB_SRC}/configure" \
  --host="${TARGET}" \
  --prefix="${LLVM_INSTALL}" \
  CC="clang --target=${TARGET} -femulated-tls" \
  CC_FOR_TARGET="clang --target=${TARGET}" \
  CC_FOR_BUILD="${CC_FOR_BUILD}" \
  AR="llvm-ar" \
  AS="clang --target=${TARGET} -integrated-as" \
  RANLIB="llvm-ranlib"

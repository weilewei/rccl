#!/usr/bin/env bash
set -euo pipefail

# Absolute paths for a minimal SPIR-V verification
SRC=/root/test/vec_add.hip
OUTDIR=/root/test_spirv
OBJ=/root/test_spirv/vec_add_spv.o
FATBIN_BIN=/root/test_spirv/vec_add_spv.hip_fatbin.bin
EXE=/root/test_spirv/vec_add_spv
ROCM_LLVM_BIN=/opt/rocm-7.0.2/llvm/bin
AMDCLANG=amdclang++

mkdir -p "$OUTDIR"
echo "[info] SRC=$SRC"
echo "[info] OUTDIR=$OUTDIR"

echo "[step] Compile object with SPIR-V and save temps"
"$AMDCLANG" -x hip --offload-arch=amdgcnspirv -c -save-temps=obj "$SRC" -o "$OBJ"

echo "[step] Check for .hip_fatbin section"
"$ROCM_LLVM_BIN/llvm-readelf" -S "$OBJ" | grep -E '\.hip_fatbin|\.llvm\.offloading' || true

echo "[step] Extract .hip_fatbin and search for SPIR-V magic (0x07230203)"
"$ROCM_LLVM_BIN/llvm-objcopy" --dump-section .hip_fatbin="$FATBIN_BIN" "$OBJ"
grep -oba $'\x03\x02\x23\x07' "$FATBIN_BIN" || echo "SPIR-V magic not found"

echo "[step] Link and run SPIR-V executable"
"$AMDCLANG" -x hip --offload-arch=amdgcnspirv "$SRC" -o "$EXE"
"$EXE"

echo "[done] Outputs in $OUTDIR"

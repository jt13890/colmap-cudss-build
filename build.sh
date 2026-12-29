#!/usr/bin/env bash
# Builds Ceres (with NVIDIA cuDSS) and COLMAP against it. Run via: pixi run -e build bash build.sh
set -euo pipefail
CERES_REF=03dd8bdad6385b42c2154ab2385dd81566086720   # cuDSS support is not in a Ceres release yet
COLMAP_REF=4.2.1
root=$PWD
jobs=${JOBS:-2}

fetch() {  # url ref dir
    git init -q "$3" && git -C "$3" fetch -q --depth 1 "$1" "$2" && git -C "$3" checkout -q FETCH_HEAD
}
mkdir -p src
fetch https://github.com/ceres-solver/ceres-solver "$CERES_REF" src/ceres
fetch https://github.com/colmap/colmap "refs/tags/$COLMAP_REF" src/colmap

common=(-GNinja -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF
        -DCMAKE_PREFIX_PATH="$CONDA_PREFIX" -DCMAKE_CUDA_ARCHITECTURES=120)   # RTX 50-series

cmake -S src/ceres -B build/ceres "${common[@]}" -DCMAKE_INSTALL_PREFIX="$root/out" \
    -DUSE_CUDA=ON -DBUILD_TESTING=OFF -DBUILD_EXAMPLES=OFF -DBUILD_BENCHMARKS=OFF
if grep -rq '^#define CERES_NO_CUDSS' build/ceres; then echo "Ceres did not find cuDSS" >&2; exit 1; fi
cmake --build build/ceres -j "$jobs"
cmake --install build/ceres

cmake -S src/colmap -B build/colmap "${common[@]}" -DCMAKE_INSTALL_PREFIX="$root/out" \
    -DCeres_DIR="$root/out/lib/cmake/Ceres" \
    -DCUDA_ENABLED=ON -DGUI_ENABLED=OFF -DOPENGL_ENABLED=OFF -DCGAL_ENABLED=OFF -DONNX_ENABLED=OFF \
    -DDOWNLOAD_ENABLED=OFF -DTESTS_ENABLED=OFF \
    -DFETCH_FAISS=OFF -DFETCH_POSELIB=OFF -DFETCH_ONNX=OFF
cmake --build build/colmap -j "$jobs"
cmake --install build/colmap

mkdir -p dist/colmap-cudss/bin
cp out/bin/colmap dist/colmap-cudss/bin/colmap.real
strip dist/colmap-cudss/bin/colmap.real || "${STRIP:-true}" dist/colmap-cudss/bin/colmap.real
cp pixi.toml pixi.lock install.sh dist/colmap-cudss/

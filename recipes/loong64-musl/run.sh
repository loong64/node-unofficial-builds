#!/usr/bin/env bash

set -e
set -x

release_urlbase="$1"
disttype="$2"
customtag="$3"
datestring="$4"
commit="$5"
fullversion="$6"
source_url="$7"
source_urlbase="$8"
config_flags="--openssl-no-asm"

cd /home/node

tar -xf node.tar.xz
cd "node-${fullversion}"

# Zig needs an explicit input language to use its C headers when probing stdin.
sed -i "/^def get_openssl_macros(/,/^def /s/args = \['-E', '-dM',/args = ['-x', 'c', '-E', '-dM',/" configure.py

# Disable Brotli's unsupported model attribute on LoongArch.
if grep -Fxq '#if BROTLI_GNUC_HAS_ATTRIBUTE(model, 3, 0, 3)' deps/brotli/c/common/platform.h; then
  curl -fsSL https://github.com/google/brotli/commit/e230f474b87134e8c6c85b630084c612057f253e.patch | git apply --directory=deps/brotli
fi

export CCACHE_BASEDIR="$PWD"
export CC_host="ccache gcc-13"
export CXX_host="ccache g++-13"
export ZIG_GLOBAL_CACHE_DIR="$HOME/.ccache/zig"
export CC="ccache zig cc -target loongarch64-linux-musl -dynamic"
export CXX="ccache zig c++ -target loongarch64-linux-musl -dynamic"
export CPPFLAGS="-g0"
export CXXFLAGS="-DHWY_BROKEN_EMU128=0 -include asm/hwcap.h"

make -j$(getconf _NPROCESSORS_ONLN) binary V= \
  DESTCPU="loong64" \
  ARCH="loong64" \
  VARIATION="musl" \
  DISTTYPE="$disttype" \
  CUSTOMTAG="$customtag" \
  DATESTRING="$datestring" \
  COMMIT="$commit" \
  RELEASE_URLBASE="$release_urlbase" \
  CONFIG_FLAGS="$config_flags"

mv node-*.tar.?z /out/

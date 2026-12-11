#!/usr/bin/env bash
# Run from a clean Bitwuzla checkout.
set -euo pipefail

platform=$1
meson setup build --default-library=shared --auto-features=disabled --force-fallback-for=cadical,symfpu \
  -Dcadical:default_library=shared
meson compile -C build bitwuzla:shared_library

version=$(meson introspect --projectinfo build | python3 -c 'import json, sys; print(json.load(sys.stdin)["version"])')
[[ "$version" =~ ^[0-9][0-9a-zA-Z.+_-]*$ ]] || { echo "Invalid version: $version" >&2; exit 1; }
sha=$(git rev-parse HEAD)
build_id="$version-${sha:0:12}"
name="bitwuzla-$build_id-$platform"
mkdir -p "$name/lib" artifacts
cp -R include "$name/"
cp COPYING "$name/bitwuzla.COPYING"
cp subprojects/cadical-*/LICENSE "$name/cadical.LICENSE"
cp subprojects/symfpu/LICENSE "$name/symfpu.LICENSE"
# Newer SymFPU revisions keep the BSD terms in a separate file.
if [[ -f subprojects/symfpu/LICENSE-BSD ]]; then
  cp subprojects/symfpu/LICENSE-BSD "$name/symfpu.LICENSE-BSD"
fi

# Older releases also build shared helper libraries and a separate CaDiCaL.
# Preserve linker names and symlinks, e.g. libbitwuzla.so -> libbitwuzla.so.0.
shopt -s nullglob
for dir in build/src build/src/lib build/subprojects/cadical-*/src; do
  for lib in "$dir"/lib*.so* "$dir"/lib*.dylib; do
    [[ -f "$lib" ]] || continue
    cp -RP "$lib" "$name/lib/"
  done
done
if [[ "$platform" == rocky8 ]]; then
  for lib in "$name"/lib/*.so*; do
    if [[ ! -L "$lib" ]]; then
      # The dynamic loader expands $ORIGIN to the directory containing the library.
      # shellcheck disable=SC2016
      patchelf --set-rpath '$ORIGIN' "$lib"
    fi
  done
  extension=so
  checksum=(sha256sum)
else
  extension=dylib
  checksum=(shasum -a 256)
fi

tar -czf "artifacts/$name.tar.gz" "$name"

# Link and solve with the extracted headers and libraries, away from the build tree.
testdir=$(mktemp -d)
trap 'rm -rf "$testdir"' EXIT
tar -xzf "artifacts/$name.tar.gz" -C "$testdir"
prefix="$testdir/$name"
test -f "$prefix/lib/libbitwuzla.$extension"
cc -I"$prefix/include" examples/c/quickstart.c -L"$prefix/lib" \
  -Wl,-rpath,"$prefix/lib" -lbitwuzla -o "$testdir/quickstart"
"$testdir/quickstart" | grep -Fx 'Bitwuzla: sat'

# Also offer individual downloads, one per linker name (skip ABI aliases).
for lib in "$prefix"/lib/lib*."$extension"; do
  stem=$(basename "$lib" ".$extension")
  [[ "$stem" == *.* ]] && continue
  cp -L "$lib" "artifacts/$stem-$build_id-$platform.$extension"
done
(
  cd artifacts
  for file in "$name.tar.gz" *."$extension"; do
    "${checksum[@]}" "$file" > "$file.sha256"
  done
)
# Both builds use the same upstream sources. Publish the licenses once.
if [[ "$platform" == rocky8 ]]; then
  for license in "$prefix"/*.COPYING "$prefix"/*.LICENSE "$prefix"/*.LICENSE-BSD; do
    cp "$license" "artifacts/$build_id-$(basename "$license")"
  done
fi

echo "build_id=$build_id" >> "${GITHUB_OUTPUT:-/dev/stdout}"

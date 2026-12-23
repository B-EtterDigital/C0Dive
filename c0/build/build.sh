#!/bin/sh
# Builds and packs C0dive for one system inside a container, so no host gets a toolchain it did not have.
# Usage: c0/build/build.sh <linux-x64|win32-x64> <commit> <out-dir>
# Runs on a build host from a clone of the fork. Writes <out>/c0dive-<system>-<commit12>.(tar.gz|zip) and its .json facts.
set -eu
system=${1:?system}; commit=${2:?commit}; out=${3:?out dir}
here=$(cd "$(dirname "$0")/../.." && pwd)
short=$(printf %.12s "$commit")
image=${C0DIVE_BUILD_IMAGE:-rust:1-bookworm}
case "$system" in
  linux-x64) target=x86_64-unknown-linux-gnu; features="--features wayland"; setup="true"; bin=c0dive; from=deskdive ;;
  win32-x64) target=x86_64-pc-windows-gnu; features=""; bin=c0dive.exe; from=deskdive.exe
    setup="apt-get update -qq && apt-get install -y -qq gcc-mingw-w64-x86-64 >/dev/null && rustup target add $target" ;;
  *) echo "no build for $system here (macOS needs a Mac)" >&2; exit 2 ;;
esac
mkdir -p "$out"; out=$(cd "$out" && pwd)
tree=$(mktemp -d "$out/tree-$system.XXXXXX"); trap 'rm -rf "$tree"' EXIT
git -C "$here" archive "$commit" | tar -x -C "$tree"
"$tree/c0/brand/apply.sh" "$tree"
docker run --rm --cpus "${C0DIVE_BUILD_CPUS:-6}" -v "$tree:/src" -v "c0dive-cargo:/usr/local/cargo/registry" -w /src "$image" \
  sh -c "$setup && cargo build --release --locked --target $target $features && chown -R $(id -u):$(id -g) target"
pack="$tree/pack"; mkdir "$pack"
cp "$tree/target/$target/release/$from" "$pack/$bin"
cp -R "$tree/LICENSE-MIT" "$tree/LICENSE-APACHE" "$tree/NOTICE" "$tree/THIRD_PARTY_LICENSES" "$pack/"
name="c0dive-$system-$short"
if [ "$system" = win32-x64 ]; then archive="$out/$name.zip"; rm -f "$archive"; (cd "$pack" && python3 -m zipfile -c "$archive" ./*)
else archive="$out/$name.tar.gz"; tar --sort=name --owner=0 --group=0 --numeric-owner -czf "$archive" -C "$pack" .; fi
sha=$(sha256sum "$archive" | cut -d' ' -f1); bsha=$(sha256sum "$pack/$bin" | cut -d' ' -f1)
printf '{"system":"%s","commit":"%s","archive":"%s","sha256":"%s","bytes":%s,"binary":"%s","binarySha256":"%s","binaryBytes":%s,"image":"%s"}\n' \
  "$system" "$commit" "$(basename "$archive")" "$sha" "$(stat -c %s "$archive")" "$bin" "$bsha" "$(stat -c %s "$pack/$bin")" \
  "$(docker image inspect --format '{{index .RepoDigests 0}}' "$image")" > "$out/$name.json"
cat "$out/$name.json"

#!/bin/sh
# The Mac build in three steps, because only the middle one needs a Mac. .github/workflows/c0dive-mac.yml runs them.
#   mac.sh tree  <commit> <out>             Linux: the branded source of <commit>, as <out>/tree.tar
#   mac.sh build <darwin-arm64|darwin-x64> <tree.tar> <out>   Mac: <out>/c0dive and <out>/about.txt
#   mac.sh pack  <system> <commit> <dir> <out>   Linux: the archive and its facts, the same shape as build.sh writes
set -eu
step=${1:?step}; shift
here=$(cd "$(dirname "$0")/../.." && pwd)
case "$step" in
  tree)
    commit=${1:?commit}; out=${2:?out}; mkdir -p "$out"; work=$(mktemp -d)
    git -C "$here" archive "$commit" | tar -x -C "$work"
    "$work/c0/brand/apply.sh" "$work"
    tar -cf "$out/tree.tar" -C "$work" .; rm -rf "$work" ;;
  build)
    system=${1:?system}; tree=${2:?tree}; out=${3:?out}; mkdir -p "$out"; out=$(cd "$out" && pwd)
    case "$system" in darwin-arm64) target=aarch64-apple-darwin ;; darwin-x64) target=x86_64-apple-darwin ;; *) echo "unknown system $system" >&2; exit 2 ;; esac
    work=$(mktemp -d); tar -xf "$tree" -C "$work"; cd "$work"
    # Rust and the Objective-C parts must name the same oldest macOS.
    export MACOSX_DEPLOYMENT_TARGET=11.0
    rustup toolchain install stable --profile minimal --no-self-update
    rustup target add --toolchain stable "$target"
    cargo +stable build --release --locked --target "$target"
    cp "target/$target/release/deskdive" "$out/c0dive"
    # Ad hoc: Apple chips start no unsigned program. This is no Apple certificate.
    codesign --force --sign - --identifier app.c0vibe.c0dive "$out/c0dive"
    codesign --verify --strict --verbose=2 "$out/c0dive"
    # What follows only describes the result, so nothing in it may end the run.
    { echo "macOS $(sw_vers -productVersion), $(xcodebuild -version | tr '\n' ' '), $(rustc +stable --version)"
      file "$out/c0dive"; codesign -dv --verbose=4 "$out/c0dive"; spctl --assess --type execute -v "$out/c0dive"
      xcrun vtool -show-build "$out/c0dive"; otool -L "$out/c0dive"
      echo "starts:"; "$out/c0dive" --version; echo "exit $?"; } > "$out/about.txt" 2>&1 || true
    cat "$out/about.txt" ;;
  pack)
    system=${1:?system}; commit=${2:?commit}; dir=${3:?dir}; out=${4:?out}; mkdir -p "$out"; out=$(cd "$out" && pwd)
    name="c0dive-$system-$(printf %.12s "$commit")"; archive="$out/$name.tar.gz"; pack=$(mktemp -d)
    git -C "$here" archive "$commit" LICENSE-MIT LICENSE-APACHE NOTICE THIRD_PARTY_LICENSES | tar -x -C "$pack"
    cp "$dir/c0dive" "$pack/c0dive"; chmod 755 "$pack" "$pack/c0dive"
    tar --sort=name --owner=0 --group=0 --numeric-owner -czf "$archive" -C "$pack" .
    printf '{"system":"%s","commit":"%s","archive":"%s","sha256":"%s","bytes":%s,"binary":"c0dive","binarySha256":"%s","binaryBytes":%s,"image":"%s"}\n' \
      "$system" "$commit" "$name.tar.gz" "$(sha256sum "$archive" | cut -d' ' -f1)" "$(stat -c %s "$archive")" \
      "$(sha256sum "$pack/c0dive" | cut -d' ' -f1)" "$(stat -c %s "$pack/c0dive")" "$(head -1 "$dir/about.txt" | tr -d '"\\')" > "$out/$name.json"
    cp "$dir/about.txt" "$out/$name.about.txt"; rm -rf "$pack"; cat "$out/$name.json" ;;
  *) echo "unknown step $step" >&2; exit 2 ;;
esac

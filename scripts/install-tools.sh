#!/bin/sh
# Installs Syft v1.57.2 into the repository's bin folder (IR-25).
#
# Downloads the release for this machine's system and architecture from Syft's GitHub releases over HTTPS, compares its
# SHA-256 checksum with the one this script carries and with the release's checksums file before anything is
# extracted, and moves the binary into bin/. Does nothing when bin/ already holds v1.57.2, and stops with a message on
# any failure. Needs curl, and sha256sum or shasum.
set -eu

version=1.57.2
releases=https://github.com/anchore/syft/releases/download
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
bin="$root/bin"

fail() {
  echo "install-tools: $*" >&2
  exit 1
}

case "$(uname -s)" in
  Linux) os=linux ;;
  Darwin) os=darwin ;;
  *) fail "unsupported system: $(uname -s); on Windows, run install-tools.ps1" ;;
esac

case "$(uname -m)" in
  x86_64 | amd64) arch=amd64 ;;
  aarch64 | arm64) arch=arm64 ;;
  *) fail "unsupported architecture: $(uname -m)" ;;
esac

# Nothing to do when bin/ already holds this version.
if [ -x "$bin/syft" ] && "$bin/syft" version 2>/dev/null | grep -Eq "^Version:[[:space:]]+$version\$"; then
  echo "Syft $version is already in $bin"
  exit 0
fi

command -v curl >/dev/null 2>&1 || fail "curl is required"
if command -v sha256sum >/dev/null 2>&1; then
  digest() { sha256sum "$1" | cut -d ' ' -f 1; }
elif command -v shasum >/dev/null 2>&1; then
  digest() { shasum -a 256 "$1" | cut -d ' ' -f 1; }
else
  fail "sha256sum or shasum is required"
fi

archive="syft_${version}_${os}_${arch}.tar.gz"
checksums="syft_${version}_checksums.txt"

# The SHA-256 of each archive this script can fetch, from Syft v1.57.2's checksums file. A download must match it as
# well as the release's own checksums file, so a replaced release asset stops the script (DR-04, U6-NFR-01).
case "$archive" in
  syft_1.57.2_darwin_amd64.tar.gz) pinned=73c6100bc43fbcc1c99aed3428d859c6289c4076be7e296dde7e427324c15908 ;;
  syft_1.57.2_darwin_arm64.tar.gz) pinned=38afbcc03a9d9afac2d7572432fd2c435e051e03930582ea90f4710ffb515224 ;;
  syft_1.57.2_linux_amd64.tar.gz) pinned=ad92bd3ec1b94a3df01d4d0aec199afa9c42b72e86da436ff5f837914d32706b ;;
  syft_1.57.2_linux_arm64.tar.gz) pinned=8efe605309c98798e1ee0cffdcf8c05ca26819b4cd44c0b03650f1e963e9bdb6 ;;
  *) fail "this script carries no checksum for $archive" ;;
esac

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT INT TERM

download() {
  curl --fail --silent --show-error --location --proto '=https' --tlsv1.2 -o "$work/$1" "$releases/v$version/$1" \
    || fail "could not download $1"
}

download "$archive"
download "$checksums"

# The checksums are compared before anything is extracted.
actual=$(digest "$work/$archive")
[ "$actual" = "$pinned" ] || fail "the checksum of $archive does not match the one this script carries"
expected=$(awk -v name="$archive" '$2 == name || $2 == "*" name { print $1 }' "$work/$checksums")
[ -n "$expected" ] || fail "$checksums does not list $archive"
[ "$actual" = "$expected" ] || fail "the checksum of $archive does not match the release's"

mkdir -p "$work/extracted"
tar -xzf "$work/$archive" -C "$work/extracted" syft || fail "could not extract syft from $archive"
mkdir -p "$bin"
mv -f "$work/extracted/syft" "$bin/syft"
chmod +x "$bin/syft"
echo "Installed Syft $version in $bin"

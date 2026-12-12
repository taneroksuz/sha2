#!/bin/bash
#
# Writes a random plaintext and its SHA2 digests, computed by OpenSSL, as hex
# files into a directory.
#
#   scripts/generate.sh <directory> <plaintext bytes>

set -e
set -o pipefail

if [ $# -ne 2 ] || ! [[ "$2" =~ ^[1-9][0-9]*$ ]]; then
  echo "usage: $0 <directory> <plaintext bytes>" >&2
  exit 2
fi

for TOOL in openssl xxd; do
  if ! command -v "$TOOL" > /dev/null; then
    echo "$TOOL is not installed" >&2
    exit 1
  fi
done

mkdir -p "$1"
cd "$1"

openssl rand -out plaintext.bin "$2"
xxd -p plaintext.bin | tr -d '\n' > plaintext.hex

for BITS in 256 512; do
  openssl dgst "-sha${BITS}" -r plaintext.bin | cut -d ' ' -f 1 > "sha2_${BITS}.hex"
done

echo "test vectors: $PWD"

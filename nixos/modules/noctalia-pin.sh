#!/usr/bin/env bash
# Refresh the stable release pin before nixos-rebuild reads it.
set -euo pipefail

pin=$(realpath -- "${1:-$(dirname -- "$0")/noctalia-pin.json}")
# pkexec starts in /root, and runuser keeps that directory after dropping privileges.
cd -- "$(dirname -- "$pin")"

tag=$(curl --connect-timeout 2 --max-time 5 -fsSL \
  https://api.github.com/repos/noctalia-dev/noctalia/releases/latest \
  | jq -er '.tag_name | select(test("^v[0-9]+\\.[0-9]+\\.[0-9]+$"))')

current=$(jq -er '.tag' "$pin")
if [ "$tag" = "$current" ]; then
  echo "уже на $tag"
  exit 0
fi

# Only download the source archive when there is a newer release.
sha=$(timeout --kill-after=2s 30s nix-prefetch-url --unpack --type sha256 \
  "https://github.com/noctalia-dev/noctalia/archive/refs/tags/$tag.tar.gz")
[[ "$sha" =~ ^[0123456789abcdfghijklmnpqrsvwxyz]{52}$ ]]

# Publish the tag and hash together so an interrupted update leaves a valid pin.
next_pin=$(mktemp "$pin.XXXXXX")
trap 'rm -f -- "$next_pin"' EXIT
jq -n --arg tag "$tag" --arg sha256 "$sha" '{tag: $tag, sha256: $sha256}' > "$next_pin"
chmod --reference="$pin" "$next_pin"
mv -f -- "$next_pin" "$pin"
echo "$current -> $tag"

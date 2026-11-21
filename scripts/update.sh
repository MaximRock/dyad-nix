#!/usr/bin/env bash
# Update dyad.nix to the latest stable Dyad release and verify the build.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dyad_nix="$repo_root/dyad.nix"
release_api="https://api.github.com/repos/dyad-sh/dyad/releases/latest"
asset_name="dyad_VERSION_amd64.deb"

for cmd in curl jq nix; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "error: $cmd is required" >&2
    exit 1
  fi
done

tag="$(
  curl -fsSL "$release_api" |
    jq -r 'select(.draft == false and .prerelease == false) | .tag_name'
)"

if [[ -z "$tag" || "$tag" == "null" ]]; then
  echo "error: could not determine the latest Dyad release" >&2
  exit 1
fi

version="${tag#v}"

current="$(sed -n -E 's/^[[:space:]]*version = "(.*)";$/\1/p' "$dyad_nix" | head -1)"
if [[ -z "$current" ]]; then
  echo "error: could not parse version from $dyad_nix" >&2
  exit 1
fi

if [[ "$version" == "$current" ]]; then
  echo "Dyad is already up to date: $current"
  exit 0
fi

asset_name="${asset_name/VERSION/$version}"
url="https://github.com/dyad-sh/dyad/releases/download/${tag}/${asset_name}"
echo "Updating Dyad ${current} -> ${version}"
echo "Fetching $url"

new_hash="$(nix store prefetch-file --json --hash-type sha256 "$url" | jq -r '.hash')"
if [[ -z "$new_hash" || "$new_hash" == "null" ]]; then
  echo "error: failed to prefetch $url" >&2
  exit 1
fi

sed -i -E "s|^([[:space:]]*)version = \"[^\"]*\";$|\1version = \"${version}\";|" "$dyad_nix"

# dyad.nix has three hash lines (upstream LICENSE, Apache-2.0, the .deb);
# only the one belonging to the release .deb must change.
perl -0777 -pi -e 's|(dyad_\$\{version\}_amd64\.deb";\s*\n\s*hash = ")[^"]*(")|${1}'"$new_hash"'${2}|' "$dyad_nix"

if ! (cd "$repo_root" && nix build .#dyad --no-link --print-out-paths); then
  echo "error: nix build .#dyad failed; dyad.nix left updated for inspection" >&2
  exit 1
fi

echo "Dyad ${version} updated successfully"

#!/bin/bash
# Called from the repository root with a stable upstream release tag.
set -euo pipefail

version=${1#v}
[[ "$version" =~ ^2\.[0-9]+\.[0-9]+$ ]] || { echo "Expected a stable v2 release" >&2; exit 1; }
app=komodo-periphery
current=$(sed -n 's|^FROM ghcr.io/moghtech/komodo-periphery:||p' "$app/Dockerfile")
[[ "$current" =~ ^2\.[0-9]+\.[0-9]+$ ]]
if [[ "$(printf '%s\n' "$current" "$version" | sort -V | tail -1)" == "$current" ]]; then
    exit 0
fi
grep -Fxq "version: \"$current\"" "$app/config.yaml" ||
    { echo "App and upstream versions differ. Review manually." >&2; exit 1; }
sed -i "s|^FROM .*komodo-periphery:.*|FROM ghcr.io/moghtech/komodo-periphery:$version|" "$app/Dockerfile"
sed -i "s/^version: .*/version: \"$version\"/" "$app/config.yaml"
sed -i "2a ## Version $version\\n- Update Periphery to [$version](https://github.com/moghtech/komodo/releases/tag/v$version).\\n" "$app/CHANGELOG.md"

#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq coreutils nix nix-update yarn-berry_4.yarn-berry-fetcher

set -o errexit -o nounset -o pipefail

packageDir=$(realpath "$(dirname "$0")")
cd "$packageDir/../../../.."

latestTag=$(
  curl --fail --silent --location ${GITHUB_TOKEN:+--user ":$GITHUB_TOKEN"} \
    https://api.github.com/repos/bitfocus/companion/releases/latest | jq --raw-output .tag_name
)
latestVersion=${latestTag#v}

if [[ "$UPDATE_NIX_OLD_VERSION" == "$latestVersion" ]]; then
  echo "bitfocus-companion is up-to-date: $UPDATE_NIX_OLD_VERSION"
  exit 0
fi

# updates the version and src hash; the offlineCache hash cannot be updated yet, since it
# depends on missing-hashes.json, which is generated from the yarn.lock of the new src
nix-update bitfocus-companion --version "$latestTag" || true

src=$(nix-build --no-out-link . --attr bitfocus-companion.src)

# the builtin surface module tarballs are pinned from this manifest, and the build asserts
# that this copy matches the one in src
jq --indent 2 --sort-keys . "$src/assets/builtin-surface-modules.json" \
  >"$packageDir/builtin-surface-modules.json"

yarn-berry-fetcher missing-hashes "$src/yarn.lock" >"$packageDir/missing-hashes.json"

nix-update bitfocus-companion --version skip

#!/usr/bin/env bash
# Upload the packaged zip to WoWInterface, listing every game version in the
# TOC's "## Interface:" line. The BigWigs packager does this too, but it
# never lists WoW Forever, which WoWInterface now has (1.60.1).
#
# Runs after the packager in .github/workflows/release.yml. Needs
# WOWI_API_TOKEN, and GITHUB_REF_NAME for the tag (or the tag as $1).
# Set WOWI_DRY_RUN=1 to print the versions without uploading.
set -euo pipefail

tag=${1:-${GITHUB_REF_NAME:-}}
toc=SMoRGsQoL.toc
api=https://api.wowinterface.com/addons

if [[ -z ${WOWI_API_TOKEN:-} && -z ${WOWI_DRY_RUN:-} ]]; then
	echo "No WOWI_API_TOKEN, skipping WoWInterface."
	exit 0
fi

addon_id=$(tr -d '\r' < "$toc" | sed -n 's/^## X-WoWI-ID: *//p')
interfaces=$(tr -d '\r' < "$toc" | sed -n 's/^## Interface: *//p' | tr -d ' ' | tr ',' ' ')
if [[ -z $addon_id || -z $interfaces || -z $tag ]]; then
	echo "Missing WoWInterface ID, Interface line or tag." >&2
	exit 1
fi

compatible_json=$(curl -sSf --retry 3 "$api/compatible.json")

# Each interface number maps to the WoWInterface version with the same
# interface, or else the newest one below it for the same game (a TOC bumped
# ahead of a patch WoWInterface does not list yet).
versions=()
for interface in $interfaces; do
	version=$(jq -r --argjson i "$interface" '
		map(.n = (.interface | tonumber? // 0))
		| map(select(.n <= $i and (.n / 1000 | floor) == ($i / 1000 | floor)))
		| max_by(.n) | .id // empty' <<< "$compatible_json")
	if [[ -z $version ]]; then
		echo "WARNING: WoWInterface has no game version for interface $interface, leaving it out."
	else
		echo "Interface $interface -> $version"
		[[ " ${versions[*]-} " == *" $version "* ]] || versions+=("$version")
	fi
done
compatible=$(IFS=,; echo "${versions[*]}")

archive=.release/SMoRGsQoL-$tag.zip
echo "Uploading $archive ($compatible) to https://www.wowinterface.com/downloads/info$addon_id"
if [[ -n ${WOWI_DRY_RUN:-} ]]; then
	exit 0
fi
if [[ ! -f $archive ]]; then
	echo "No $archive from the packager." >&2
	exit 1
fi

status=$(curl -sS --retry 3 --retry-delay 10 -o wowi-result.json -w "%{http_code}" \
	-H "x-api-token: $WOWI_API_TOKEN" \
	-F "id=$addon_id" \
	-F "version=$tag" \
	-F "compatible=$compatible" \
	-F "changelog=<CHANGELOG.md" \
	-F "updatefile=@$archive" \
	"$api/update")
if [[ $status == 202 ]]; then
	echo "Success!"
else
	echo "Error! ($status)" >&2
	cat wowi-result.json >&2 || true
	exit 1
fi

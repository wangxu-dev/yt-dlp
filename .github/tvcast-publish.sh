#!/usr/bin/env bash
set -euo pipefail
tag="$GITHUB_REF_NAME"
version="${tag#tvcast-}"
server=https://tvcast.wangxu.dev
if gh release view "$tag" >/dev/null 2>&1; then
  gh release download "$tag" --pattern yt-dlp --pattern yt-dlp.sha256 --clobber
  sha256sum --check yt-dlp.sha256
else
  sha256sum yt-dlp > yt-dlp.sha256
  gh release create "$tag" yt-dlp yt-dlp.sha256 --verify-tag --latest \
    --title "TVCast engine $version" --notes "TVCast zipapp based on yt-dlp $UPSTREAM_VERSION with bundled EJS. Compare changes: https://github.com/$GITHUB_REPOSITORY/compare/yt-dlp:yt-dlp:$UPSTREAM_VERSION...$GITHUB_SHA"
fi
hash=$(sha256sum yt-dlp | cut -d' ' -f1)
audience="$server/api/publish/engine/$version/$hash"
jwt=$(curl -fsS -G -H "Authorization: Bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" \
  --data-urlencode "audience=$audience" "$ACTIONS_ID_TOKEN_REQUEST_URL" | jq -er .value)
echo "::add-mask::$jwt"
curl -fsS --retry 3 -X PUT "$server/api/publish/engine" \
  -H "Authorization: Bearer $jwt" -H "X-Version: $version" -H "X-SHA256: $hash" \
  -H "Content-Type: application/octet-stream" --data-binary @yt-dlp | jq -e --arg hash "$hash" '.sha256 == $hash'
curl -fsS --retry 3 "$server/engine/latest.json" | jq -e --arg hash "$hash" '.sha256 == $hash'
test "$(curl -fsS --retry 3 "$server/engine/yt-dlp" | sha256sum | cut -d' ' -f1)" = "$hash"

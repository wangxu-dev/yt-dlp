#!/usr/bin/env bash
# Publish the checked-out tvcast commit, using the release date in China.
set -euo pipefail
test "$(git branch --show-current)" = tvcast
test -z "$(git status --porcelain)"
day=$(TZ=Asia/Shanghai date +%Y.%m.%d)
latest=$(git ls-remote --refs --tags origin "tvcast-$day.*" |
  sed -nE 's/.*\.([0-9]{6})$/\1/p' | sort | tail -1)
printf -v tag 'tvcast-%s.%06d' "$day" "$((10#${latest:-0} + 1))"
git tag -a "$tag" -m "TVCast engine ${tag#tvcast-}"
git push --atomic origin tvcast "refs/tags/$tag"

#!/usr/bin/env bash
set -euo pipefail
git fetch ./candidate.bundle HEAD
test "$(git rev-parse FETCH_HEAD)" = "$CANDIDATE"
git merge-base --is-ancestor "$GITHUB_SHA" "$CANDIDATE"
test "$(git ls-remote origin refs/heads/custom | cut -f1)" = "$GITHUB_SHA"
test "$(gh api repos/perfree/deskglaze/releases/latest --jq .tag_name)" = "$TAG"
git fetch --no-tags https://github.com/perfree/deskglaze.git "refs/tags/$TAG"
git merge-base --is-ancestor 'FETCH_HEAD^{commit}' "$CANDIDATE"
for arch in x64 arm64; do
  f="zips/DeskGlaze-$TAG-$arch.zip"
  unzip -tq "$f"
  test "$(stat -c%s "$f")" -le 16777216
done
# Fast-forward only. A manual fix or upstream workflow change must not be overwritten.
gh api --method POST "repos/$GITHUB_REPOSITORY/merge-upstream" -f branch=main
git push --atomic origin "$CANDIDATE:refs/heads/custom" "$CANDIDATE:refs/tags/$TAG"
notes="KeeVor 定制版，基于上游 $TAG。窗口动画资源默认始终保留。
可在设置的窗口动画中改为 4 秒、30 秒、1 分钟或 5 分钟。
内置更新只跟随 KeeVor/deskglaze，插件仍来自官方插件仓库。

[查看上游更新说明](https://github.com/perfree/deskglaze/releases/tag/$TAG)"
draft=$(gh api "repos/$GITHUB_REPOSITORY/releases?per_page=100" --jq ".[] | select(.tag_name==\"$TAG\" and .draft) | .id")
if [[ -z "$draft" ]]; then
  gh release create "$TAG" --verify-tag --draft --title "DeskGlaze $TAG · KeeVor" --notes "$notes"
fi
gh release upload "$TAG" "zips/DeskGlaze-$TAG-x64.zip" "zips/DeskGlaze-$TAG-arm64.zip" --clobber
gh release view "$TAG" --json assets > uploaded.json
for f in zips/DeskGlaze-"$TAG"-{x64,arm64}.zip; do
  jq -e --arg name "$(basename "$f")" --arg digest "sha256:$(sha256sum "$f" | cut -d' ' -f1)" '.assets | any(.name==$name and .digest==$digest)' uploaded.json
done
gh release edit "$TAG" --draft=false --latest
echo "[Published $TAG](https://github.com/$GITHUB_REPOSITORY/releases/tag/$TAG)" >> "$GITHUB_STEP_SUMMARY"

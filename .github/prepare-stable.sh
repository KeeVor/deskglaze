#!/usr/bin/env bash
set -euo pipefail
up=perfree/deskglaze
tag=$(gh api "repos/$up/releases/latest" --jq 'select(.draft==false and .prerelease==false) | .tag_name')
[[ $tag =~ ^v[0-9]{1,6}\.[0-9]{1,6}\.[0-9]{1,6}$ ]] || { echo "::error::Unexpected release tag"; exit 1; }
echo "tag=$tag" >> "$GITHUB_OUTPUT"
echo "Upstream [$tag](https://github.com/$up/releases/tag/$tag)" >> "$GITHUB_STEP_SUMMARY"
current=$(gh api "repos/$GITHUB_REPOSITORY/releases?per_page=100" --jq '[.[] | select(.draft==false and .prerelease==false) | .tag_name][0] // ""')
if [[ -n "$current" ]]; then
  [[ "$current" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
  if [[ "$tag" == "$current" || "$(printf '%s\n' "$tag" "$current" | sort -V | tail -1)" != "$tag" ]]; then
    echo "Already published $current. No new stable release." | tee -a "$GITHUB_STEP_SUMMARY"
    exit 0
  fi
fi
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
# Keep upstream tags out of the fork's release tag namespace.
git fetch --no-tags "https://github.com/$up.git" "refs/tags/$tag"
stable=$(git rev-parse 'FETCH_HEAD^{commit}')
if ! git merge --no-edit --no-ff -m "Merge $up $tag" "$stable"; then
  echo "::error::Merge failed for $tag. Resolve on custom and rerun."
  git diff --name-only --diff-filter=U | tee -a "$GITHUB_STEP_SUMMARY"
  exit 1
fi
git merge-base --is-ancestor "$stable" HEAD
python3 - "$tag" <<'PY'
import pathlib, sys, tomllib
version = tomllib.loads(pathlib.Path("Cargo.toml").read_text())["package"]["version"]
if "v" + version != sys.argv[1]:
    sys.exit("Cargo version does not match release tag")
PY
grep -Fq 'const REPO: &str = "KeeVor/deskglaze";' src/update.rs
grep -Fq 'release_due(RETENTION.load' src/fx.rs
grep -Fq 'fx::set_retention(' src/app.rs
grep -Fq 't!("set.fx_keep")' src/settings.rs
grep -Fq 'r.slide(t!("set.speed"), "speed"' src/settings.rs
echo "Candidate $(git rev-parse HEAD) includes upstream $stable." >> "$GITHUB_STEP_SUMMARY"
if [[ "$CHECK_ONLY" == true ]]; then exit 0; fi
git bundle create candidate.bundle HEAD
echo "sha=$(git rev-parse HEAD)" >> "$GITHUB_OUTPUT"

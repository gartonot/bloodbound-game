#!/usr/bin/env bash
set -euo pipefail

version_at() {
  git show "$1:project.godot" | sed -n 's/^config\/version="\([^"]*\)"$/\1/p'
}

version=$(version_at HEAD)
number='(0|[1-9][0-9]*)'
[[ $version =~ ^$number\.$number\.$number$ ]] || { echo "Expected X.Y.Z in project.godot"; exit 1; }
tag="v$version"
ref=HEAD
if git show-ref --verify --quiet "refs/tags/$tag"; then
  git merge-base --is-ancestor "$tag" HEAD
  [[ $(version_at "$tag") == "$version" ]]
  if gh release view "$tag" >/dev/null 2>&1; then
    echo "Release $tag already exists."
    exit 0
  fi
  ref=$tag
fi

notes=$(mktemp)
trap 'rm -f "$notes"' EXIT
git show "$ref:CHANGELOG.md" | awk -v heading="## [$version] " '
  /^## / { active = index($0, heading) == 1; next }
  /^\[[^]]+\]:/ { active = 0 }
  active { print }
' > "$notes"
grep -q '[^[:space:]]' "$notes" || { echo "Missing release notes for $tag"; exit 1; }

if [[ $ref == HEAD ]]; then
  git -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
    tag -a "$tag" -m "Bloodbound $tag"
  git push origin "refs/tags/$tag"
fi
gh release create "$tag" --verify-tag --title "Bloodbound $tag" --notes-file "$notes"

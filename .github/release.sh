#!/usr/bin/env bash
set -euo pipefail

version_at() {
  git show "$1:project.godot" | sed -n 's/^config\/version="\([^"]*\)"$/\1/p'
}

version=$(version_at HEAD)
number='(0|[1-9][0-9]*)'
[[ $version =~ ^$number\.$number\.$number$ ]] || { echo "Expected X.Y.Z in project.godot"; exit 1; }
tag="v$version"
if [[ -n ${RELEASE_TAG:-} && $RELEASE_TAG != "$tag" ]]; then
  echo "Release tag does not match the game version"; exit 1
fi
ref=HEAD
asset="Bloodbound-$tag-windows-x86_64.exe"
existing=false
if git show-ref --verify --quiet "refs/tags/$tag"; then
  git merge-base --is-ancestor "$tag" HEAD
  [[ $(version_at "$tag") == "$version" ]]
  ref=$tag
  if names=$(gh release view "$tag" --json assets --jq '.assets[] | select(.state == "uploaded" and .size > 0) | .name'); then
    if grep -Fxq "$asset" <<< "$names"; then
      echo "$asset is already published."
      exit 0
    fi
    existing=true
  fi
fi

out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
git show "$ref:CHANGELOG.md" | awk -v heading="## [$version] " '
  /^## / { active = index($0, heading) == 1; next }
  /^\[[^]]+\]:/ { active = 0 }
  active { print }
' > "$out/notes.md"
grep -q '[^[:space:]]' "$out/notes.md" || { echo "Missing release notes for $tag"; exit 1; }

env -u GH_TOKEN bash .github/build-windows.sh "$ref" "$out/$asset"
if [[ $existing == true ]]; then
  gh release upload "$tag" "$out/$asset"
else
  if [[ $ref == HEAD ]]; then
    git -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
      tag -a "$tag" -m "Bloodbound $tag"
    git -c credential.helper='!gh auth git-credential' push origin "refs/tags/$tag"
  fi
  gh release create "$tag" --verify-tag --title "Bloodbound $tag" --notes-file "$out/notes.md" "$out/$asset"
fi

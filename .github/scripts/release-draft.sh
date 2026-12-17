#!/usr/bin/env bash
set -euo pipefail

tag="${GITHUB_REF_NAME:?Missing tag name}"
if [[ "${GITHUB_REF_TYPE:?Missing ref type}" != tag || ! "$tag" =~ ^v[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
  echo "Expected a filename-safe version tag beginning with v: ${tag}" >&2
  exit 1
fi

archive="ai-from-hell-${tag}-web.zip"
checksum="${archive}.sha256"
cd release-assets
test -s "$archive"
test -s "$checksum"
expected=$(sha256sum "$archive" | cut -d ' ' -f 1)
if [[ "$(< "$checksum")" != "${expected}  ${archive}" ]]; then
  echo "Checksum file does not match the archive name and SHA256 digest" >&2
  exit 1
fi
sha256sum --check "$checksum"
size=$(stat -c %s "$archive")

# The tag must still exist on GitHub and resolve to the commit that produced this run.
remote_ref=$(gh api "repos/${GH_REPO}/git/ref/tags/${tag}" --jq .ref)
test "$remote_ref" = "refs/tags/${tag}"
remote_commit=$(gh api "repos/${GH_REPO}/commits/${tag}" --jq .sha)
if [[ "$remote_commit" != "$GITHUB_SHA" ]]; then
  echo "Remote tag ${tag} resolves to ${remote_commit}, but this run built ${GITHUB_SHA}" >&2
  exit 1
fi

release_json="${RUNNER_TEMP}/release-draft.json"
release_error="${RUNNER_TEMP}/release-draft-error.txt"
if gh api "repos/${GH_REPO}/releases/tags/${tag}" > "$release_json" 2> "$release_error"; then
  status=reused
elif grep -q 'HTTP 404' "$release_error"; then
  # A missing release is the only API failure that permits creation.
  status=created
  gh release create "$tag" --repo "$GH_REPO" --verify-tag --draft \
    --title "AI From Hell ${tag}" --generate-notes
  gh api "repos/${GH_REPO}/releases/tags/${tag}" > "$release_json"
else
  echo "Could not inspect release for ${tag}:" >&2
  sed -n '1,12p' "$release_error" >&2
  exit 1
fi

if [[ "$(jq -r .draft "$release_json")" != true ]]; then
  echo "Release ${tag} is already published; refusing to modify it" >&2
  exit 1
fi
if [[ "$(jq -r .tag_name "$release_json")" != "$tag" ]]; then
  echo "Release tag does not match ${tag}" >&2
  exit 1
fi
release_url=$(jq -r .html_url "$release_json")

# Existing assets must match the verified files exactly. Never clobber them.
asset_names=$(jq -r '.assets[].name' "$release_json")
while IFS= read -r name; do
  [[ -z "$name" ]] && continue
  if [[ "$name" != "$archive" && "$name" != "$checksum" ]]; then
    echo "Unexpected existing release asset: ${name}" >&2
    exit 1
  fi
done <<< "$asset_names"

for name in "$archive" "$checksum"; do
  count=$(jq --arg name "$name" '[.assets[] | select(.name == $name)] | length' "$release_json")
  if (( count > 1 )); then
    echo "Duplicate release asset: ${name}" >&2
    exit 1
  fi
  if (( count == 1 )); then
    mkdir -p "${RUNNER_TEMP}/existing-release-assets"
    gh release download "$tag" --repo "$GH_REPO" --pattern "$name" \
      --dir "${RUNNER_TEMP}/existing-release-assets"
    if ! cmp -s "$name" "${RUNNER_TEMP}/existing-release-assets/${name}"; then
      echo "Conflicting release asset: ${name}" >&2
      exit 1
    fi
  fi
done

for name in "$archive" "$checksum"; do
  if ! jq -e --arg name "$name" '.assets[] | select(.name == $name)' "$release_json" > /dev/null; then
    gh release upload "$tag" "$name" --repo "$GH_REPO"
  fi
done

{
  echo '### GitHub Release draft'
  echo "- Git tag: \`${tag}\`"
  echo "- Source commit SHA: \`${GITHUB_SHA}\`"
  echo "- Release draft: ${release_url}"
  echo "- Archive: \`${archive}\` (${size} bytes)"
  echo '- SHA256 verification: PASS'
  echo "- Draft status: ${status}"
  echo "- Publish after review: \`gh release edit '${tag}' --repo '${GH_REPO}' --draft=false\`"
} >> "$GITHUB_STEP_SUMMARY"

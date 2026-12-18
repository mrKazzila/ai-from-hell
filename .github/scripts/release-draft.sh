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
release_list="${RUNNER_TEMP}/release-list.json"
load_release() {
  # GitHub's release-by-tag endpoint returns 404 for drafts. The list includes
  # drafts visible to this token, including one created by an earlier run.
  if ! gh api --paginate --slurp "repos/${GH_REPO}/releases?per_page=100" > "$release_list"; then
    echo "Could not inspect releases for ${tag}" >&2
    exit 1
  fi
  local count
  if ! count=$(jq --arg tag "$tag" '[.[][] | select(.tag_name == $tag)] | length' "$release_list"); then
    echo "Could not parse releases for ${tag}" >&2
    exit 1
  fi
  if (( count > 1 )); then
    echo "Multiple releases found for ${tag}" >&2
    exit 1
  fi
  jq --arg tag "$tag" '.[][] | select(.tag_name == $tag)' "$release_list" > "$release_json"
  (( count == 1 ))
}

if load_release; then
  status=reused
else
  status=created
  # gh uploads the assets using the release returned by its create request.
  # A draft may not appear in the list immediately, even with contents:write.
  release_url=$(gh release create "$tag" "$archive" "$checksum" \
    --repo "$GH_REPO" --verify-tag --draft \
    --title "AI From Hell ${tag}" --generate-notes)
fi

if [[ "$status" == reused ]]; then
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
fi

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

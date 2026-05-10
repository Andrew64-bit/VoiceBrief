#!/usr/bin/env bash
set -euo pipefail

# Apply branch protection using GitHub REST API.
# Requires env var GITHUB_ADMIN_TOKEN with repo admin privileges and GITHUB_REPOSITORY (owner/repo).
# Usage: GITHUB_ADMIN_TOKEN=... GITHUB_REPOSITORY=owner/repo ./scripts/apply_branch_protection.sh main

BRANCH=${1:-main}

if [ -z "${GITHUB_ADMIN_TOKEN:-}" ]; then
  echo "Please set GITHUB_ADMIN_TOKEN with admin privileges" >&2
  exit 1
fi
if [ -z "${GITHUB_REPOSITORY:-}" ]; then
  echo "Please set GITHUB_REPOSITORY (owner/repo)" >&2
  exit 1
fi

API_URL="https://api.github.com/repos/${GITHUB_REPOSITORY}/branches/${BRANCH}/protection"

echo "Applying branch protection to ${GITHUB_REPOSITORY}/${BRANCH}"

curl -X PUT "$API_URL" \
  -H "Authorization: token ${GITHUB_ADMIN_TOKEN}" \
  -H "Accept: application/vnd.github+json" \
  -d '{
    "required_status_checks": {
      "strict": true,
      "contexts": ["ci"]
    },
    "enforce_admins": true,
    "required_pull_request_reviews": {
      "dismiss_stale_reviews": true,
      "require_code_owner_reviews": false,
      "required_approving_review_count": 1
    },
    "restrictions": null
  }'

echo "Done. Verify branch protection in repository settings or via API."

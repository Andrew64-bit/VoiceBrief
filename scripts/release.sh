#!/usr/bin/env bash
set -euo pipefail

# Simple release script: create tag, push and create GitHub release (if `gh` available)
# Usage: ./scripts/release.sh v1.0.0 "Release notes here"

VERSION=${1:-}
BODY=${2:-}

if [ -z "$VERSION" ]; then
  echo "Usage: $0 <version> [release-notes]"
  exit 1
fi

echo "Creating git tag $VERSION"
git tag -a "$VERSION" -m "Release $VERSION"
git push origin "$VERSION"

if command -v gh >/dev/null 2>&1; then
  echo "Creating GitHub release via gh"
  if [ -z "$BODY" ]; then
    gh release create "$VERSION" --notes "Release $VERSION"
  else
    gh release create "$VERSION" --notes "$BODY"
  fi
else
  echo "gh CLI not found; create release on GitHub web UI or install gh." >&2
fi

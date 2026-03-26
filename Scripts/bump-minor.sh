#!/bin/bash
# bump-minor.sh
# Increments the MINOR component of MARKETING_VERSION in the Xcode project.
# Resets the PATCH component to 0.  Called automatically by the pre-commit hook.

set -e

REPO_ROOT="$(git rev-parse --show-toplevel)"
PBXPROJ="$REPO_ROOT/Mantlebox.xcodeproj/project.pbxproj"

# Read the current version (first occurrence is enough; both configs stay in sync)
CURRENT=$(grep 'MARKETING_VERSION' "$PBXPROJ" \
  | head -1 \
  | sed 's/.*MARKETING_VERSION = //; s/;//; s/[[:space:]]//g')

if [[ -z "$CURRENT" ]]; then
  echo "bump-minor: ERROR — could not find MARKETING_VERSION in $PBXPROJ" >&2
  exit 1
fi

# Parse MAJOR.MINOR.PATCH (handles missing patch component gracefully)
IFS='.' read -r MAJOR MINOR PATCH <<< "$CURRENT"
MAJOR="${MAJOR:-0}"
MINOR="${MINOR:-0}"

NEW_VERSION="$MAJOR.$((MINOR + 1)).0"

# Replace both Debug and Release occurrences
sed -i '' \
  "s/MARKETING_VERSION = ${CURRENT};/MARKETING_VERSION = ${NEW_VERSION};/g" \
  "$PBXPROJ"

echo "bump-minor: $CURRENT → $NEW_VERSION"

#!/bin/bash
# bump-patch.sh
# Increments the PATCH component of MARKETING_VERSION in the Xcode project.
# MAJOR and MINOR are managed manually.  Called automatically by the pre-commit hook.

set -e

REPO_ROOT="$(git rev-parse --show-toplevel)"
PBXPROJ="$REPO_ROOT/Mantlebox.xcodeproj/project.pbxproj"

# Read the current version (first occurrence is enough; both configs stay in sync)
CURRENT=$(grep 'MARKETING_VERSION' "$PBXPROJ" \
  | head -1 \
  | sed 's/.*MARKETING_VERSION = //; s/;//; s/[[:space:]]//g')

if [[ -z "$CURRENT" ]]; then
  echo "bump-patch: ERROR — could not find MARKETING_VERSION in $PBXPROJ" >&2
  exit 1
fi

# Parse MAJOR.MINOR.PATCH (defaults patch to 0 if missing)
IFS='.' read -r MAJOR MINOR PATCH <<< "$CURRENT"
MAJOR="${MAJOR:-0}"
MINOR="${MINOR:-0}"
PATCH="${PATCH:-0}"

NEW_VERSION="$MAJOR.$MINOR.$((PATCH + 1))"

# Replace both Debug and Release occurrences
sed -i '' \
  "s/MARKETING_VERSION = ${CURRENT};/MARKETING_VERSION = ${NEW_VERSION};/g" \
  "$PBXPROJ"

echo "bump-patch: $CURRENT → $NEW_VERSION"

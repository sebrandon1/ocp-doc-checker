#!/bin/bash
set -e

source "$(dirname "$0")/lib-json.sh"

echo "Testing specific URL replacement expectation..."

INPUT_URL="https://docs.redhat.com/en/documentation/openshift_container_platform/4.17/html-single/disconnected_environments/index#mirroring-image-set-full"

# Run checker (will exit 1 for outdated, but that's expected)
OUTPUT=$(./ocp-doc-checker -url "$INPUT_URL" -json 2>&1) || true

# The newest reported version's URL must be the input URL with only the version
# segment swapped. Which release is newest depends on the live docs, so derive
# it from the tool's own output instead of hardcoding one.
LATEST_VERSION=$(json_get '.latest_version' "$OUTPUT")
EXPECTED_URL="${INPUT_URL/4.17/$LATEST_VERSION}"
ACTUAL_URL=$(json_get '.newer_versions[-1].url' "$OUTPUT")

if [ "$ACTUAL_URL" != "$EXPECTED_URL" ]; then
  echo "❌ FAIL: URL replacement mismatch"
  echo "  Expected: $EXPECTED_URL"
  echo "  Actual:   $ACTUAL_URL"
  exit 1
fi

echo "✅ PASS: Test 5 passed - correct URL replacement"

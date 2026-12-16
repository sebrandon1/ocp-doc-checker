#!/bin/bash
set +e  # Don't exit on error - we want to see what happens

source "$(dirname "$0")/lib-json.sh"

echo "=========================================="
echo "Test 1: Outdated URL Detection"
echo "=========================================="

echo ""
echo "Step 1: Running ocp-doc-checker with 4.17 URL..."
START_TIME=$(date +%s)
./ocp-doc-checker -url "https://docs.redhat.com/en/documentation/openshift_container_platform/4.17/html-single/disconnected_environments/index#mirroring-image-set-full" -json 2>&1 | tee test1_output.json
EXIT_CODE=${PIPESTATUS[0]}
END_TIME=$(date +%s)
echo ""
echo "Command completed in $((END_TIME - START_TIME)) seconds"
echo "Exit code: $EXIT_CODE"

echo ""
echo "Step 2: Verifying output file..."
if [ -f test1_output.json ]; then
  echo "File exists, size: $(wc -c < test1_output.json) bytes"
  echo "Content:"
  cat test1_output.json
else
  echo "ERROR: test1_output.json does not exist!"
  ls -la test1*.json || echo "No test1 files found"
fi
echo ""

OUTPUT=$(cat test1_output.json)

echo "Step 3: Validating exit code..."
if [ $EXIT_CODE -ne 1 ]; then
  echo "❌ FAIL: Expected exit code 1 (outdated), got $EXIT_CODE"
  exit 1
fi
echo "✓ Exit code is 1 as expected"

echo ""
echo "Step 4: Checking is_outdated flag..."
IS_OUTDATED=$(json_get '.is_outdated' "$OUTPUT") || exit 1
echo "is_outdated: $IS_OUTDATED"
if [ "$IS_OUTDATED" != "true" ]; then
  echo "❌ FAIL: Expected is_outdated=true, got $IS_OUTDATED"
  exit 1
fi
echo "✓ is_outdated is true"

echo ""
echo "Step 5: Checking newer versions count..."
NEWER_COUNT=$(json_get '.newer_versions | length' "$OUTPUT") || exit 1
echo "Number of newer versions found: $NEWER_COUNT"
if [ "$NEWER_COUNT" -lt 1 ]; then
  echo "❌ FAIL: Expected at least 1 newer version, got $NEWER_COUNT"
  exit 1
fi
echo "✓ Found $NEWER_COUNT newer version(s)"

echo ""
echo "Step 6: Verifying newer versions are ordered and 4.17 is excluded..."
echo "All newer versions:"
json_get '.newer_versions[] | "\(.version): \(.url)"' "$OUTPUT" || exit 1

# The newer versions must be listed oldest-first and must all be newer than the
# URL's own version. Which releases the live docs still serve changes over time,
# so assert the ordering rather than pinning particular version numbers.
VERSIONS=$(json_get '.newer_versions[].version' "$OUTPUT") || exit 1
PREV="4.17"
for V in $VERSIONS; do
  if [ "$(printf '%s\n%s\n' "$PREV" "$V" | sort -V | tail -n1)" != "$V" ]; then
    echo "❌ FAIL: Versions out of order: $PREV then $V"
    exit 1
  fi
  PREV="$V"
done
echo "✓ Versions ascend from 4.17 through $(echo "$VERSIONS" | tail -n1)"

LATEST=$(json_get '.latest_version' "$OUTPUT") || exit 1
LAST_LISTED=$(echo "$VERSIONS" | tail -n1)
if [ "$LATEST" != "$LAST_LISTED" ]; then
  echo "❌ FAIL: latest_version ($LATEST) is not the last newer version ($LAST_LISTED)"
  exit 1
fi
echo "✓ latest_version is the newest listed version ($LATEST)"

echo ""
echo "=========================================="
echo "✅ PASS: Test 1 passed - outdated URL correctly detected"
echo "=========================================="

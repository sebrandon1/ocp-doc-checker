#!/bin/bash
# Shared helpers for the integration test scripts.

# json_get <jq-filter> <payload>
#
# Prints the filter's result for <payload>. Fails when <payload> is not valid
# JSON, so a blocked or crashed run (which prints an error message instead of
# JSON) can never be mistaken for an empty-but-successful result.
json_get() {
    local filter="$1" payload="$2"

    if ! printf '%s' "$payload" | jq -e . >/dev/null 2>&1; then
        echo "❌ FAIL: expected JSON from ocp-doc-checker, got:" >&2
        printf '%s\n' "$payload" >&2
        return 1
    fi

    printf '%s' "$payload" | jq -r "$filter"
}

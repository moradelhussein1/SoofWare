#!/usr/bin/env bash

set -uo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." &&
    pwd) || exit 1

source "$ROOT/guard/checks.sh"

TEST_DIR=$(mktemp -d)

trap 'rm -rf -- "$TEST_DIR"' EXIT

passed=0
failed=0

assert_equal() {
    local name="$1"
    local expected="$2"
    local actual="$3"

    if [[ "$actual" == "$expected" ]]; then

        echo "PASS: $name"
        passed=$((passed + 1))

    else

        echo "FAIL: $name"
        echo "  Expected: $expected"
        echo "  Actual:   $actual"
        failed=$((failed + 1))

    fi
}

echo "=============================="
echo "    SoofWare Guard Test Suite"
echo "=============================="

echo
echo "=== Authentication Tests ==="

count=$(count_failed_login_events <<'JSON'
{"SYSLOG_IDENTIFIER":"sshd","MESSAGE":"Failed password for invalid user demo"}
{"SYSLOG_IDENTIFIER":"sudo","MESSAGE":"pam_unix(sudo:auth): authentication failure"}
{"SYSLOG_IDENTIFIER":"sshd","MESSAGE":"Accepted password for demo"}
JSON
)

assert_equal "Failed login parsing" 2 "$count"

assert_equal "Zero failed logins" OK \
    "$(classify_failed_logins 0)"

assert_equal "Below warning threshold" OK \
    "$(classify_failed_logins 2)"

assert_equal "Warning boundary" WARNING \
    "$(classify_failed_logins 3)"

assert_equal "Critical boundary" CRITICAL \
    "$(classify_failed_logins 5)"

assert_equal "Missing login data" UNAVAILABLE \
    "$(classify_failed_logins null)"

echo
echo "=== Listening Port Tests ==="

export GUARD_STATE_DIR="$TEST_DIR/ports"

PORT_MODE=normal

ss() {
    echo "tcp LISTEN 0 128 127.0.0.1:22 0.0.0.0:*"
    echo "udp UNCONN 0 0 127.0.0.1:53 0.0.0.0:*"

    if [[ "$PORT_MODE" == "new" ]]; then
        echo "tcp LISTEN 0 128 127.0.0.1:18081 0.0.0.0:*"
        echo "tcp LISTEN 0 128 127.0.0.1:8080 0.0.0.0:*"
    fi
}

initialize_port_baseline

assert_equal "Normal port baseline" '[]' \
    "$(get_new_listening_ports | jq -c .)"

PORT_MODE=new

assert_equal "New listening port detected" '[8080,18081]' \
    "$(get_new_listening_ports | jq -c .)"

PORT_MODE=normal

assert_equal "Port recovery" '[]' \
    "$(get_new_listening_ports | jq -c .)"

unset -f ss

echo
echo "=== Suspicious Process Tests ==="

processes=$(detect_suspicious_processes \
    "$ROOT/config/guard_watchlist.txt" <<'DATA'
100 systemd
200 firefox
300 ncat
400 bash
500 socat
DATA
)

assert_equal "Suspicious process count" 2 \
    "$(jq length <<< "$processes")"

assert_equal "Detected process PID" 300 \
    "$(jq -r '.[0].pid' <<< "$processes")"

assert_equal "Detected process name" socat \
    "$(jq -r '.[1].name' <<< "$processes")"

echo
echo "=== File Integrity Tests ==="

export GUARD_STATE_DIR="$TEST_DIR/integrity"

export GUARD_INTEGRITY_WATCHLIST="$TEST_DIR/files.txt"

protected="$TEST_DIR/protected.txt"

echo "Original content" > "$protected"

printf '%s\n' "$protected" > \
    "$GUARD_INTEGRITY_WATCHLIST"

initialize_integrity_baseline

assert_equal "Unchanged file" 0 \
    "$(get_modified_files | jq length)"

echo "Modified content" >> "$protected"

assert_equal "Modified file detected" 1 \
    "$(get_modified_files | jq length)"

echo "Original content" > "$protected"

assert_equal "File recovery" 0 \
    "$(get_modified_files | jq length)"

rm "$protected"

assert_equal "Deleted file detected" 1 \
    "$(get_modified_files | jq length)"

echo
echo "=== Guard Integration Tests ==="

(
    export GUARD_STATE_DIR="$TEST_DIR/runner"
    export GUARD_DATA_DIR="$TEST_DIR/data"

    source "$ROOT/guard/guard.sh"

    get_failed_logins() {
        echo "$MOCK_LOGINS"
    }

    get_new_listening_ports() {
        echo "$MOCK_PORTS"
    }

    get_suspicious_processes() {
        echo '[]'
    }

    get_modified_files() {
        echo "$MOCK_FILES"
    }

    MOCK_LOGINS=0
    MOCK_PORTS='[]'
    MOCK_FILES='[]'

    collect_guard_status >/dev/null

    assert_equal "Healthy overall status" OK \
        "$(jq -r .status "$STATUS_FILE")"

    MOCK_PORTS='[8080,18081]'

    collect_guard_status >/dev/null

    assert_equal "New port warning status" WARNING \
        "$(jq -r .status "$STATUS_FILE")"

    assert_equal "Active threat detected" 1 \
        "$(jq -r .active_threats "$STATUS_FILE")"

    assert_equal "Warning alert written" NEW_PORT \
        "$(tail -n 1 "$ALERTS_FILE" | jq -r .event)"

    before=$(wc -l < "$ALERTS_FILE")

    collect_guard_status >/dev/null

    assert_equal "Duplicate alerts prevented" "$before" \
        "$(wc -l < "$ALERTS_FILE")"

    MOCK_FILES='["/test/protected.txt"]'

    collect_guard_status >/dev/null

    assert_equal "Critical priority" CRITICAL \
        "$(jq -r .status "$STATUS_FILE")"

    assert_equal "Multiple active checks" 2 \
        "$(jq -r .active_threats "$STATUS_FILE")"

    MOCK_PORTS='[]'
    MOCK_FILES='[]'

    collect_guard_status >/dev/null

    assert_equal "Overall recovery" OK \
        "$(jq -r .status "$STATUS_FILE")"

    assert_equal "Recovery alert recorded" \
        FILE_INTEGRITY_RECOVERED \
        "$(tail -n 1 "$ALERTS_FILE" | jq -r .event)"

    MOCK_LOGINS=null

    collect_guard_status >/dev/null

    assert_equal "Unavailable data not healthy" UNAVAILABLE \
        "$(jq -r .status "$STATUS_FILE")"

    assert_equal "Readable JSON permissions" 644 \
        "$(stat -c '%a' "$STATUS_FILE")"

    printf '%s %s\n' "$passed" "$failed" \
        > "$TEST_DIR/results.txt"
)

if [[ ! -f "$TEST_DIR/results.txt" ]]; then
    echo "Integration tests failed to complete."
    exit 1
fi

read -r passed failed < "$TEST_DIR/results.txt"

echo
echo "=============================="
echo "Passed: $passed"
echo "Failed: $failed"
echo "Total:  $((passed + failed))"
echo "=============================="

if (( failed > 0 )); then

    echo "SOME GUARD TESTS FAILED"
    exit 1

else

    echo "ALL GUARD TESTS PASSED"
    exit 0

fi

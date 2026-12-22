#!/usr/bin/env bash

# Count recognized authentication failure events
count_failed_login_events() {
    jq -s '
        [
            .[]
            | select((.MESSAGE | type) == "string")
            | (.SYSLOG_IDENTIFIER // "") as $source
            | select(
                (
                    ($source | test("^sshd(-session|-auth)?$"))
                    and
                    (.MESSAGE | test(
                        "^Failed (password|keyboard-interactive(/pam)?) for ";
                        "i"
                    ))
                )
                or
                (
                    ($source | test("^(sudo|su|login|gdm-password)$"))
                    and
                    (.MESSAGE | test(
                        "authentication failure";
                        "i"
                    ))
                )
            )
        ] | length
    '
}

# Read authentication events from the system journal

guard_journalctl() {
    local args=()

    if [[ -n "${GUARD_JOURNAL_DIRECTORY:-}" ]]; then
        args+=(--directory="$GUARD_JOURNAL_DIRECTORY")
    fi

    command journalctl "${args[@]}" "$@"
}

get_failed_logins() {
    local window="${GUARD_LOGIN_WINDOW_MINUTES:-5}"
    local entries
    local probe

    command -v journalctl >/dev/null 2>&1 || return 1
    command -v jq >/dev/null 2>&1 || return 1

    [[ "$window" =~ ^[1-9][0-9]{0,3}$ ]] || return 1

    # Check that the system journal is accessible
    probe=$(guard_journalctl --system -q -n 1 \
        -o json --no-pager 2>/dev/null) || return 1

    [[ -n "$probe" ]] || return 1

    entries=$(guard_journalctl --system \
        --since "$window minutes ago" \
        -t sshd \
        -t sshd-session \
        -t sshd-auth \
        -t sudo \
        -t su \
        -t login \
        -t gdm-password \
        -o json \
        --quiet \
        --no-pager 2>/dev/null) || return 1

    printf '%s\n' "$entries" |
        count_failed_login_events
}

# Classify authentication event count
classify_failed_logins() {
    local count="${1:-null}"
    local warning="${GUARD_LOGIN_WARNING:-3}"
    local critical="${GUARD_LOGIN_CRITICAL:-5}"

    if ! [[ "$count" =~ ^[0-9]+$ ]]; then
        echo "UNAVAILABLE"

    elif (( count >= critical )); then
        echo "CRITICAL"

    elif (( count >= warning )); then
        echo "WARNING"

    else
        echo "OK"
    fi
}

# Extract listening TCP/UDP port numbers
get_listening_ports() {
    local output
    local ports

    output=$(ss -H -lntu 2>/dev/null) || return 1

    ports=$(printf '%s\n' "$output" | awk '
        NF {
            port = $5
            sub(/^.*:/, "", port)

            if (port !~ /^[0-9]+$/ ||
                (port + 0) < 1 || (port + 0) > 65535) {
                exit 1
            }

            print port
        }
    ') || return 1

    if [[ -n "$ports" ]]; then
        printf '%s\n' "$ports" | LC_ALL=C sort -u
    fi
}

# Create the initial trusted port baseline
initialize_port_baseline() {
    local state_dir="${GUARD_STATE_DIR:-.runtime/guard}"
    local baseline="$state_dir/ports.baseline"
    local ports
    local temporary

    mkdir -p "$state_dir" || return 1

    if [[ -f "$baseline" ]]; then
        return 0
    fi

    ports=$(get_listening_ports) || return 1

    temporary=$(mktemp "$state_dir/.ports.XXXXXX") ||
        return 1

    if [[ -n "$ports" ]]; then
        printf '%s\n' "$ports" > "$temporary" || {
            rm -f -- "$temporary"
            return 1
        }
    fi

    mv -- "$temporary" "$baseline"
}

# Compare current ports with baseline
get_new_listening_ports() {
    local state_dir="${GUARD_STATE_DIR:-.runtime/guard}"
    local baseline="$state_dir/ports.baseline"
    local current
    local new_ports

    [[ -r "$baseline" ]] || return 1

    LC_ALL=C sort -cu "$baseline" || return 1

    current=$(get_listening_ports) || return 1

    new_ports=$(
        if [[ -n "$current" ]]; then
            printf '%s\n' "$current"
        fi | LC_ALL=C comm -13 "$baseline" -
    ) || return 1

    printf '%s' "$new_ports" |
        jq -Rs '
            split("\n")
            | map(select(length > 0) | tonumber)
            | sort
        '
}

# Match running processes against a configurable watchlist
detect_suspicious_processes() {
    local watchlist="$1"

    [[ -r "$watchlist" ]] || return 1

    jq -Rs --rawfile watchlist "$watchlist" '
        (
            $watchlist
            | split("\n")
            | map(gsub("^\\s+|\\s+$"; ""))
            | map(select(length > 0))
            | map(select(startswith("#") | not))
        ) as $names

        | if ($names | length) == 0 then
            error("Empty process watchlist")
          else
            [
                split("\n")[]
                | select(test("\\S"))
                | capture(
                    "^\\s*(?<pid>[0-9]+)\\s+(?<name>.*)$"
                  )
                | .pid |= tonumber
                | . as $process

                | select(
                    $names | index($process.name)
                  )
            ]
          end
    '
}

# Read the current process table
get_suspicious_processes() {
    local script_dir
    local watchlist
    local processes

    script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" &&
        pwd) || return 1

    watchlist="${GUARD_PROCESS_WATCHLIST:-$script_dir/../config/guard_watchlist.txt}"

    processes=$(LC_ALL=C ps -eo pid=,comm=) || return 1

    [[ -n "$processes" ]] || return 1

    printf '%s\n' "$processes" |
        detect_suspicious_processes "$watchlist"
}

# Calculate SHA-256 hash for a readable file
get_file_hash() {
    local file="${GUARD_HOST_ROOT:-}$1"
    local result
    local hash

    [[ -f "$file" && -r "$file" ]] || return 1

    result=$(sha256sum < "$file") || return 1
    hash="${result%% *}"

    [[ "$hash" =~ ^[a-f0-9]{64}$ ]] || return 1

    printf '%s\n' "$hash"
}

# Create trusted file integrity baseline
initialize_integrity_baseline() {
    local state_dir="${GUARD_STATE_DIR:-.runtime/guard}"
    local baseline="$state_dir/integrity.baseline.json"
    local script_dir
    local watchlist
    local path hash temporary
    local records='[]'

    script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" &&
        pwd) || return 1

    watchlist="${GUARD_INTEGRITY_WATCHLIST:-$script_dir/../config/guard_integrity_files.txt}"

    mkdir -p "$state_dir" || return 1

    [[ -f "$baseline" ]] && return 0

    [[ -r "$watchlist" ]] || return 1

    while IFS= read -r path || [[ -n "$path" ]]; do

        [[ -z "$path" || "$path" == \#* ]] && continue

        [[ "$path" == /* ]] || return 1

        hash=$(get_file_hash "$path") || return 1

        records=$(jq \
            --arg path "$path" \
            --arg hash "$hash" \
            '. + [{path: $path, sha256: $hash}]' \
            <<< "$records") || return 1

    done < "$watchlist"

    jq -e 'length > 0' <<< "$records" \
        >/dev/null || return 1

    temporary=$(mktemp "$state_dir/.integrity.XXXXXX") ||
        return 1

    if ! printf '%s\n' "$records" > "$temporary"; then
        rm -f -- "$temporary"
        return 1
    fi

    mv -- "$temporary" "$baseline"
}

# Detect modified or deleted monitored files
get_modified_files() {
    local state_dir="${GUARD_STATE_DIR:-.runtime/guard}"
    local baseline="$state_dir/integrity.baseline.json"
    local modified='[]'
    local entries entry path expected current

    [[ -r "$baseline" ]] || return 1

    entries=$(jq -ce '
        if type == "array" and length > 0
            and all(.[];
                (.path | type == "string")
                and
                (.sha256 | test("^[a-f0-9]{64}$"))
            )
        then .[]
        else error("Invalid integrity baseline")
        end
    ' "$baseline") || return 1

    while IFS= read -r entry; do

        path=$(jq -r '.path' <<< "$entry")
        expected=$(jq -r '.sha256' <<< "$entry")

        if [[ ! -e "${GUARD_HOST_ROOT:-}$path" && ! -L "${GUARD_HOST_ROOT:-}$path" ]]; then
            current="DELETED"
        else
            current=$(get_file_hash "$path") || return 1
        fi

        if [[ "$current" != "$expected" ]]; then

            modified=$(jq --arg path "$path" \
                '. + [$path]' <<< "$modified") || return 1

        fi

    done <<< "$entries"

    printf '%s\n' "$modified"
}

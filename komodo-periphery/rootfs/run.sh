#!/bin/bash
set -euo pipefail

options=/data/options.json
if ! jq -e 'type == "object"' "$options" >/dev/null; then
    echo "Expected a Home Assistant options object in $options" >&2
    exit 1
fi

option() {
    # jq's // would replace an explicit false with the default.
    jq -r --arg name "$1" --arg fallback "$2" \
        'if .[$name] == null or .[$name] == "" then $fallback else .[$name] end' "$options"
}

list() {
    jq -r --arg name "$1" '(.[$name] // []) | join(",")' "$options"
}

# Use only the add-on options, ignoring the image's /config file discovery.
unset PERIPHERY_CONFIG_PATHS
export PERIPHERY_ROOT_DIRECTORY=/data
export PERIPHERY_PRIVATE_KEY=file:/data/periphery.key

fail() {
    echo "$1" >&2
    exit 1
}

mode=$(option connection_mode inbound)
keys=$(list core_public_keys)
if [[ -n "${keys//[[:space:],]/}" ]]; then
    export PERIPHERY_CORE_PUBLIC_KEYS="$keys"
elif [[ "$mode" == inbound ]]; then
    fail "Set core_public_keys before starting. Periphery 2.4 removed passkey authentication."
fi

case "$mode" in
    inbound)
        # Periphery manages TLS files under /data/ssl.
        export PERIPHERY_SERVER_ENABLED=true PERIPHERY_PORT=8120
        PERIPHERY_SSL_ENABLED=$(option ssl_enabled true)
        export PERIPHERY_SSL_ENABLED
        ;;
    outbound)
        PERIPHERY_CORE_ADDRESS=$(option core_url "")
        PERIPHERY_CONNECT_AS=$(option connect_as "")
        [[ "$PERIPHERY_CORE_ADDRESS" =~ ^(https|wss)://[^[:space:],@/?#]+/?$ ]] ||
            fail "Set core_url to a single https:// or wss:// Core address."
        [[ -n "${PERIPHERY_CONNECT_AS//[[:space:]]/}" ]] ||
            fail "Set connect_as to the server name in Core."
        export PERIPHERY_SERVER_ENABLED=false
        export PERIPHERY_CORE_ADDRESS PERIPHERY_CONNECT_AS
        onboarding_key=$(option onboarding_key "")
        if [[ -n "$onboarding_key" ]]; then
            export PERIPHERY_ONBOARDING_KEY="$onboarding_key"
        fi
        ;;
    *) fail "Unknown connection_mode. Choose inbound or outbound." ;;
esac

PERIPHERY_STACK_DIR=$(option stack_directory /share/komodo/stacks)
PERIPHERY_REPO_DIR=$(option repo_directory /share/komodo/repos)
PERIPHERY_BUILD_DIR=$(option build_directory /share/komodo/builds)
mkdir -p -- "$PERIPHERY_STACK_DIR" "$PERIPHERY_REPO_DIR" "$PERIPHERY_BUILD_DIR"
export PERIPHERY_STACK_DIR PERIPHERY_REPO_DIR PERIPHERY_BUILD_DIR

PERIPHERY_DISABLE_TERMINALS=$(option disable_terminals false)
PERIPHERY_DISABLE_CONTAINER_TERMINALS=$(option disable_container_exec false)
export PERIPHERY_DISABLE_TERMINALS PERIPHERY_DISABLE_CONTAINER_TERMINALS

PERIPHERY_STATS_POLLING_RATE=$(option monitoring_interval 30-sec)
PERIPHERY_CONTAINER_STATS_POLLING_RATE=$(option container_stats_interval 1-min)
PERIPHERY_INCLUDE_DISK_MOUNTS=$(list include_disk_mounts)
PERIPHERY_EXCLUDE_DISK_MOUNTS=$(list exclude_disk_mounts)
# Docker exposes one filesystem at several paths. Count it once unless
# the user selected specific mounts. Keep distinct media disks visible.
if [[ -z "$PERIPHERY_INCLUDE_DISK_MOUNTS" ]]; then
    PERIPHERY_EXCLUDE_DISK_MOUNTS=$(awk -v skip="$PERIPHERY_EXCLUDE_DISK_MOUNTS" '
        BEGIN {
            n = split(skip, paths, ",")
            for (i = 1; i <= n; i++) excluded[paths[i]] = 1
            n = split("/share /media /data /config /etc/hostname /etc/hosts /etc/resolv.conf", paths)
        }
        { device[$5] = $3 }
        END {
            for (i = 1; i <= n; i++) {
                path = paths[i]
                if (!(path in device) || path in excluded) continue
                if (seen[device[path]]++) skip = skip (skip ? "," : "") path
            }
            print skip
        }' /proc/self/mountinfo)
fi
export PERIPHERY_STATS_POLLING_RATE PERIPHERY_CONTAINER_STATS_POLLING_RATE
export PERIPHERY_INCLUDE_DISK_MOUNTS PERIPHERY_EXCLUDE_DISK_MOUNTS

PERIPHERY_LOGGING_LEVEL=$(option logging_level info)
export PERIPHERY_LOGGING_LEVEL PERIPHERY_LOGGING_ANSI=false
exec periphery

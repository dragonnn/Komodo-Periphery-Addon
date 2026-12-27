#!/bin/bash
set -e

option() {
    jq -r --arg field "$1" --arg default "${2:-}" 'if .[$field] == null then $default else .[$field] end' /data/options.json
}

# Get configuration from Home Assistant
core_url=$(option 'core_url' '')
passkey=$(option 'passkey' '')
core_public_keys=$(jq -r '(.core_public_keys // []) | join(",")' /data/options.json) || exit 1
ssl_enabled=$(option 'ssl_enabled' 'false')
logging_level=$(option 'logging_level' 'info')
disable_terminals=$(option 'disable_terminals' 'false')
disable_container_exec=$(option 'disable_container_exec' 'false')
monitoring_interval=$(option 'monitoring_interval' '30-sec')
container_stats_interval=$(option 'container_stats_interval' '1-min')
stack_directory=$(option 'stack_directory' '/share/komodo/stacks')
repo_directory=$(option 'repo_directory' '/share/komodo/repos')
build_directory=$(option 'build_directory' '/share/komodo/builds')

# 2.4 ignores passkeys. Never accept an arbitrary first inbound connection.
if [[ -z "${core_public_keys//[[:space:],]/}" ]]; then
    echo "Set core_public_keys before starting. Periphery 2.4 removed passkey authentication."
    exit 1
fi

mkdir -p /etc/komodo/ssl "${stack_directory}" "${repo_directory}" "${build_directory}"

# Get Home Assistant internal IP for SSL certificate (prefer IPv4)
# hostname -i can return multiple IPs (IPv6 and IPv4), we need just one IPv4
ALL_IPS=$(hostname -i 2>/dev/null || echo "")
HA_IP=""
for ip in ${ALL_IPS}; do
    # Skip IPv6 addresses (contain colons)
    if [[ ! "${ip}" =~ : ]]; then
        HA_IP="${ip}"
        break
    fi
done
# Fallback if no IPv4 found
if [[ -z "${HA_IP}" ]]; then
    HA_IP=$(ip route get 1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if ($i=="src") print $(i+1)}' || echo "127.0.0.1")
fi
# Final fallback
if [[ -z "${HA_IP}" ]]; then
    HA_IP="127.0.0.1"
fi
echo "Using IP address for SSL certificate: ${HA_IP}"

# Configure Komodo Periphery environment variables
export PERIPHERY_PORT="8120"
export PERIPHERY_BIND_IP="[::]"
export PERIPHERY_ROOT_DIRECTORY="/etc/komodo"
export PERIPHERY_PRIVATE_KEY="file:/data/periphery.key"
if [[ -n "${core_public_keys}" ]]; then
    export PERIPHERY_CORE_PUBLIC_KEYS="${core_public_keys}"
fi

# Directory overrides
export PERIPHERY_STACK_DIR="${stack_directory}"
export PERIPHERY_REPO_DIR="${repo_directory}"
export PERIPHERY_BUILD_DIR="${build_directory}"

# Terminal configuration
export PERIPHERY_DISABLE_TERMINALS="${disable_terminals}"
export PERIPHERY_DISABLE_CONTAINER_EXEC="${disable_container_exec}"

# Monitoring configuration
export PERIPHERY_STATS_POLLING_RATE="${monitoring_interval}"
export PERIPHERY_CONTAINER_STATS_POLLING_RATE="${container_stats_interval}"

# Create minimal periphery config file for core connection mode
if [[ -z "${passkey}" ]]; then
    echo "Creating config file for core connection mode (no passkeys)"
    cat > /etc/komodo/periphery.config.toml << EOF
# Komodo Periphery Configuration for Core Connection
port = 8120
bind_ip = "[::]"
root_directory = "/etc/komodo"
repo_dir = "${repo_directory}"
stack_dir = "${stack_directory}"
build_dir = "${build_directory}"
disable_terminals = ${disable_terminals}
disable_container_exec = ${disable_container_exec}
stats_polling_rate = "${monitoring_interval}"
container_stats_polling_rate = "${container_stats_interval}"
ssl_enabled = ${ssl_enabled}
ssl_key_file = "/etc/komodo/ssl/key.pem"
ssl_cert_file = "/etc/komodo/ssl/cert.pem"

# Empty passkeys array for core connection
passkeys = []
EOF
else
    echo "Creating config file with passkey authentication"
    cat > /etc/komodo/periphery.config.toml << EOF
# Komodo Periphery Configuration with Passkey
port = 8120
bind_ip = "[::]"
root_directory = "/etc/komodo"
repo_dir = "${repo_directory}"
stack_dir = "${stack_directory}"
build_dir = "${build_directory}"
disable_terminals = ${disable_terminals}
disable_container_exec = ${disable_container_exec}
stats_polling_rate = "${monitoring_interval}"
container_stats_polling_rate = "${container_stats_interval}"
ssl_enabled = ${ssl_enabled}
ssl_key_file = "/etc/komodo/ssl/key.pem"
ssl_cert_file = "/etc/komodo/ssl/cert.pem"

# Passkey for authentication
passkeys = ["${passkey}"]
EOF
fi

# SSL configuration
export PERIPHERY_SSL_ENABLED="${ssl_enabled}"
export PERIPHERY_SSL_KEY_FILE="/etc/komodo/ssl/key.pem"
export PERIPHERY_SSL_CERT_FILE="/etc/komodo/ssl/cert.pem"

# Logging configuration
export PERIPHERY_LOGGING_LEVEL="${logging_level}"
export PERIPHERY_LOGGING_STDIO="standard"
export PERIPHERY_LOGGING_PRETTY="false"

# Disk mount filtering
include_mounts=$(jq -r '.include_disk_mounts | join(",")' /data/options.json)
exclude_mounts=$(jq -r '.exclude_disk_mounts | join(",")' /data/options.json)

if [[ "${include_mounts}" != "null" && "${include_mounts}" != "[]" ]]; then
    export PERIPHERY_INCLUDE_DISK_MOUNTS="${include_mounts}"
fi

if [[ "${exclude_mounts}" != "null" && "${exclude_mounts}" != "[]" ]]; then
    export PERIPHERY_EXCLUDE_DISK_MOUNTS="${exclude_mounts}"
fi

# Additional config
export TZ="Europe/Berlin"

# SSL Certificate handling - use /data/ssl for persistence across restarts
SSL_DATA_DIR="/data/ssl"
SSL_KOMODO_DIR="/etc/komodo/ssl"

if [[ "${ssl_enabled}" == "true" ]]; then
    mkdir -p "${SSL_DATA_DIR}"
    mkdir -p "${SSL_KOMODO_DIR}"

    # Check for existing certificates in persistent storage
    if [[ -f "${SSL_DATA_DIR}/cert.pem" && -f "${SSL_DATA_DIR}/key.pem" ]]; then
        echo "Using existing SSL certificates from persistent storage"
        cp "${SSL_DATA_DIR}/cert.pem" "${SSL_KOMODO_DIR}/cert.pem"
        cp "${SSL_DATA_DIR}/key.pem" "${SSL_KOMODO_DIR}/key.pem"
        chmod 600 "${SSL_KOMODO_DIR}/key.pem"
        chmod 644 "${SSL_KOMODO_DIR}/cert.pem"
    else
        echo "Generating self-signed SSL certificates..."

        # Check if openssl is available
        if ! command -v openssl >/dev/null 2>&1; then
            echo "OpenSSL is not installed - cannot generate SSL certificates"
            echo "Disabling SSL and continuing without encryption"
            ssl_enabled="false"
            export PERIPHERY_SSL_ENABLED="false"
        else
            # Generate certificates with proper error handling
            if openssl req -x509 -newkey rsa:4096 \
                -keyout "${SSL_DATA_DIR}/key.pem" \
                -out "${SSL_DATA_DIR}/cert.pem" \
                -days 365 -nodes \
                -subj "/C=DE/ST=State/L=City/O=HomeAssistant/OU=Komodo/CN=${HA_IP}" \
                -addext "subjectAltName=IP:${HA_IP},IP:127.0.0.1,DNS:localhost,DNS:homeassistant.local" 2>&1; then

                # Verify certificates were created
                if [[ -f "${SSL_DATA_DIR}/cert.pem" && -f "${SSL_DATA_DIR}/key.pem" ]]; then
                    echo "SSL certificates generated successfully"

                    # Copy to komodo directory
                    cp "${SSL_DATA_DIR}/cert.pem" "${SSL_KOMODO_DIR}/cert.pem"
                    cp "${SSL_DATA_DIR}/key.pem" "${SSL_KOMODO_DIR}/key.pem"
                    chmod 600 "${SSL_KOMODO_DIR}/key.pem"
                    chmod 644 "${SSL_KOMODO_DIR}/cert.pem"
                    chmod 600 "${SSL_DATA_DIR}/key.pem"
                    chmod 644 "${SSL_DATA_DIR}/cert.pem"
                else
                    echo "SSL certificate files were not created"
                    echo "Disabling SSL and continuing without encryption"
                    ssl_enabled="false"
                    export PERIPHERY_SSL_ENABLED="false"
                fi
            else
                echo "Failed to generate SSL certificates"
                echo "Disabling SSL and continuing without encryption"
                ssl_enabled="false"
                export PERIPHERY_SSL_ENABLED="false"
            fi
        fi
    fi

    # Final verification before starting with SSL
    if [[ "${ssl_enabled}" == "true" ]]; then
        if [[ ! -f "${SSL_KOMODO_DIR}/cert.pem" || ! -f "${SSL_KOMODO_DIR}/key.pem" ]]; then
            echo "SSL certificates not found in ${SSL_KOMODO_DIR}"
            echo "Disabling SSL and continuing without encryption"
            ssl_enabled="false"
            export PERIPHERY_SSL_ENABLED="false"
        else
            echo "SSL certificates verified at ${SSL_KOMODO_DIR}"
        fi
    fi
fi

# Update config file if SSL was disabled during certificate generation
# This ensures the config matches the actual SSL state
sed -i "s/ssl_enabled = true/ssl_enabled = ${ssl_enabled}/" /etc/komodo/periphery.config.toml

echo "Komodo Periphery configuration prepared"
echo "Stack directory: ${stack_directory}"
echo "Repo directory: ${repo_directory}"
echo "Build directory: ${build_directory}"
echo "SSL enabled: ${ssl_enabled}"
echo "Passkey: [redacted]"

if [[ -n "${core_url}" ]]; then
    echo "Core URL: ${core_url}"
    echo "This periphery is configured to connect to a remote core"
else
    echo "No core URL configured - this periphery runs standalone"
fi

exec periphery --config-path /etc/komodo/periphery.config.toml

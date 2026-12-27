#!/bin/bash
# Exercise real Periphery in a disposable container without networking or Docker access.
set -euo pipefail
docker run --rm --network none -i "${1:-komodo-ha:local-test}" bash -es <<'TEST'
set -uo pipefail
mkdir -p /data/ssl /share/komodo/stacks

reject() {
    echo "$1" > /data/options.json
    if timeout 4 /run.sh > /tmp/log 2>&1; then exit 1; fi
    grep -Fq "$2" /tmp/log
}

start() {
    /run.sh > /tmp/log 2>&1 &
    pid=$!
    for _ in {1..100}; do
        if grep -Fq "$1" /tmp/log; then return; fi
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.1
    done
    echo "Missing startup message: $1" >&2
    exit 1
}

stop() {
    kill "$pid"
    wait "$pid" || [[ $? == 143 ]]
}

reject '{"passkey":"legacy"}' 'core_public_keys'
reject '{"core_public_keys":[" "]}' 'core_public_keys'
reject 'invalid' 'Expected a Home Assistant options object'

# Simulate a 2.3 installation with its original X25519 identity and TLS files.
openssl genpkey -algorithm X25519 -out /data/periphery.key
identity=$(openssl pkey -in /data/periphery.key -pubout -outform DER | base64 -w0)
openssl req -x509 -newkey rsa:2048 -nodes -subj /CN=existing \
    -keyout /data/ssl/key.pem -out /data/ssl/cert.pem 2>/dev/null
sha256sum /data/ssl/*.pem > /tmp/before
echo existing > /share/komodo/stacks/marker
core=$(openssl genpkey -algorithm X25519 | openssl pkey -pubout -outform DER | base64 -w0)
jq -n --arg key "$core" '{core_public_keys:[$key],core_url:"",passkey:"",
    disable_container_exec:true,exclude_disk_mounts:["/dev","/sys"]}' > /data/options.json

for run in upgrade restart; do
    start 'Server starting on https://[::]:8120'
    curl -ksS --max-time 3 https://127.0.0.1:8120/ -o /dev/null
    grep -Fq "Public Key: $identity" /tmp/log
    grep -Fq "$core" /tmp/log
    grep -Fq 'disable_container_terminals: true' /tmp/log
    grep -Fq 'exclude_disk_mounts: ["/dev", "/sys"' /tmp/log
    # Docker's standard bind mounts normally live on the same filesystem.
    if [[ $(stat -c %d /etc/hostname) == "$(stat -c %d /etc/hosts)" ]]; then
        grep -Fq '"/etc/hosts"' /tmp/log
    fi
    sha256sum -c /tmp/before
    test -d /share/komodo/repos
    test -d /share/komodo/builds
    grep -qx existing /share/komodo/stacks/marker
    stop
    echo "Passed inbound $run"
done

jq '.include_disk_mounts=["/etc/hostname","/etc/hosts"] | .ssl_enabled=false | .repo_directory="/share/custom repos"' /data/options.json > /tmp/options
cp /tmp/options /data/options.json
start 'Server starting on http://[::]:8120'
grep -Fq 'include_disk_mounts: ["/etc/hostname", "/etc/hosts"]' /tmp/log
grep -Fq 'exclude_disk_mounts: ["/dev", "/sys"]' /tmp/log
test -d '/share/custom repos'
stop
echo "Passed custom paths and explicit HTTP"

reject '{"connection_mode":"outbound"}' 'core_url'
reject '{"connection_mode":"outbound","core_url":"https://localhost"}' 'connect_as'
reject '{"connection_mode":"outbound","core_url":"http://localhost","connect_as":"ha"}' 'core_url'
reject '{"connection_mode":"typo"}' 'connection_mode'

echo '{"connection_mode":"outbound","core_url":"https://127.0.0.1:9120","connect_as":"ha","onboarding_key":"test-private-value"}' > /data/options.json
start 'Initiating outbound connection to wss://127.0.0.1:9120/ws/periphery?server=ha'
grep -Fq 'server_enabled: Some(false)' /tmp/log
if grep -Eq 'Server starting on|test-private-value' /tmp/log; then exit 1; fi
stop
jq --arg key "$core" 'del(.onboarding_key) | .core_public_keys=[$key]' /data/options.json > /tmp/options
cp /tmp/options /data/options.json
start 'Initiating outbound connection'
grep -Fq 'onboarding_key: None' /tmp/log
grep -Fq "$core" /tmp/log
stop
echo "Passed outbound startup with and without onboarding"
TEST

# Komodo Periphery

## Upgrade from this fork's 2.1.3

1. Back up the Core database and keys, the Home Assistant app data, and the shared Komodo directories. Upgrade Core first. Read the [2.4 upgrade and downgrade notes](https://docs.mogh.tech/komodo/docs/releases/v2.4.0).
2. In Core's settings, copy the Core public key. Configure it under `core_public_keys` before updating. An existing list of trusted keys still works. Periphery 2.4 removed passkeys, so this app refuses inbound startup without a trusted key.
3. Update the existing app in place. Keep the same repository and slug. Do not uninstall. Periphery keeps its identity in `/data/periphery.key`, TLS files in `/data/ssl/` and other key material in `/data/keys/`. It may upgrade the key file format.
4. Verify the server is connected in Core and existing stacks are visible. To roll back, restore the matching pre-upgrade backup along with the old app version.

## Inbound setup

Core connects to this app on TCP port 8120. Disable protection mode for Docker API access. Set the following options, replacing the example with the public key from Core.

```yaml
core_public_keys:
  - "REPLACE_WITH_CORE_PUBLIC_KEY"
ssl_enabled: true
```

Set the server address in Core to `https://<home-assistant-host>:8120`. Restrict access to Core. Compare the public key in the app log with the key shown in Core before approving a new identity.

The default stack, repository and build directories remain under `/share/komodo/` in `stacks`, `repos` and `builds`. Back up this shared storage separately from app data. Keep custom paths on persistent storage.

## Outbound setup

Choose this mode when Periphery should initiate the connection. Inbound remains the default even if you previously entered a `core_url`. For a new server, create a server onboarding key in Core and configure the app as follows.

```yaml
connection_mode: outbound
core_url: "https://komodo.example.com"
connect_as: "home-assistant"
onboarding_key: "REPLACE_WITH_TEMPORARY_ONBOARDING_KEY"
core_public_keys:
  - "REPLACE_WITH_CORE_PUBLIC_KEY"
```

Use a single HTTPS or WSS address with a trusted TLS certificate, including the port if needed. Use the exact server name in Core. For an existing server, check its connection direction and registered public key before switching. Remove the reusable onboarding key from the app and revoke it in Core once connected. Restart to confirm reconnection.

Pinning the Core public key is recommended. With an empty list in outbound mode, Periphery trusts the first successful login and saves the key under `/data/keys/`. Outbound mode disables the listener. You can clear the host port mapping in Home Assistant. The `ssl_enabled` option only affects inbound connections.

See [Komodo's connection guide](https://docs.mogh.tech/komodo/docs/setup/connect-servers) for onboarding and key rotation.

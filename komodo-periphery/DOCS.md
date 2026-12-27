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

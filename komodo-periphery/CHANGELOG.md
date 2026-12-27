## What's changed

## Version 2.4.0
- Pin Periphery to 2.4.0. Upgrade Core first and back up Core and the add-on before updating. Older versions cannot read upgraded private keys.
- Passkey authentication has been removed upstream. Set `core_public_keys` to the trusted Core public key before updating an inbound installation.
- Keep existing identity, certificates, port, shared paths and polling options. Add optional outbound onboarding.
- Use the official image, its connection health check and native TLS handling.
- Enable host PID access for network and process monitoring. Deduplicate common disk mounts. Remove SYS_ADMIN, full hardware access and the shared /ssl mapping.
- See the [migration guide](https://github.com/dragonnn/Komodo-Periphery-Addon/blob/main/komodo-periphery/DOCS.md) before updating.

## Version 2.1.3
- Pin Periphery 2.3.4.

## Version 2.1.2
- Add Core public key authentication.

## Version 2.1.1
- Pin Periphery 2.3.3.

## Version 2.1.0
- Updated Docker CLI installation to use official Docker repository for better API compatibility
- S6-overlay now automatically fetches the latest version at build time
- Bashio now automatically fetches the latest version at build time
- Fixed IPv4/IPv6 handling for SSL certificate generation
- Improved SSL certificate handling with persistent storage across add-on restarts
- Enhanced SSL error handling with graceful fallback to non-SSL mode

## Version 2.0.0
- Updated add-on version to 2.0.0
- Add-on now always uses the latest version of Komodo Periphery from upstream
- Komodo Periphery binary is pulled from the official `ghcr.io/moghtech/komodo-periphery:latest` image at build time
- The add-on version is now independent of the underlying Komodo Periphery version

## Version 1.18.4
- Initial release of Komodo Periphery Home Assistant Add-on
- Support for Komodo Periphery (initially v1.18.4)
- Docker container management capabilities
- Core connection mode and standalone mode support
- SSL/TLS encryption support
- Multi-architecture support (amd64, aarch64)

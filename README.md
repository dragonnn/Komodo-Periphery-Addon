# Komodo Periphery for Home Assistant

Run the [Komodo](https://github.com/moghtech/komodo) agent on an amd64 or aarch64 Home Assistant host. Core can monitor the host, inspect containers and manage Docker stacks. This fork builds locally from a pinned official Periphery image.

[![Add this repository to Home Assistant](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fdragonnn%2FKomodo-Periphery-Addon)

## Install or upgrade

1. Add `https://github.com/dragonnn/Komodo-Periphery-Addon` to the Home Assistant app store repositories and install **Komodo Periphery**. Existing users of this fork should update in place.
2. Follow the [setup and migration guide](komodo-periphery/DOCS.md) before starting. Upgrade Core first and back up the database, keys, app and shared directories. Version 2.4 removes passkeys.
3. Choose how to connect. By default Core connects to port 8120 over HTTPS using your trusted Core public key. Outbound mode connects to Core over a secure WebSocket.
4. Verify the connection in Core and check host statistics after two polling intervals.

**Security** — This app requires protection mode off. Docker access gives Core extensive control over the host. Host PID access exposes processes and enables host network statistics. Review the [permissions](SECURITY.md) before installing.

See the [changelog](komodo-periphery/CHANGELOG.md) and [maintenance guide](.github/CONTRIBUTING.md). This project builds on [cgfm's original add-on](https://github.com/cgfm/Komodo-Periphery-Addon).

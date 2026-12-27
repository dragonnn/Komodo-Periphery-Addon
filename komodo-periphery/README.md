# Komodo Periphery

Connect a Home Assistant host to Komodo Core for host metrics and Docker management. Available on amd64 and aarch64.

Inbound HTTPS uses the Core public key and port 8120 by default. Outbound mode supports onboarding from Periphery. Both modes retain the same agent identity and shared stack directories.

Read the [setup and migration guide](DOCS.md) before upgrading. Periphery 2.4 removed passkey authentication. This app needs Docker API and host PID access with protection mode off.

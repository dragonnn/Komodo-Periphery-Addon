# Security

Only connect a trusted Core. This app needs protection mode off for the Docker API and host PID namespace.

- Docker socket access effectively grants administrative control of the host. Disabling terminal and container exec features reduces direct shell access, but Core can still deploy privileged containers.
- Host PID access lets Periphery collect process statistics and physical network counters. Process names and arguments may expose sensitive information to Core users. Avoid passing secrets in command lines.
- The app can modify shared files, media and its own configuration. It does not request full hardware access, additional Linux capabilities or host networking. The default AppArmor policy remains enabled.
- Restrict inbound port 8120 to Core and leave TLS enabled. Pin trusted Core public keys. Remove and revoke onboarding keys after enrollment.
- Protect app backups, which include identity keys and may include credentials. Review upstream release notes before merging update PRs.

## Reporting problems

Do not publish secrets, private logs or vulnerability details in issues. Use GitHub's private vulnerability reporting option if enabled. Otherwise request a private contact channel from the maintainer without disclosing details. For upstream issues see [Komodo's security page](https://github.com/moghtech/komodo/security).

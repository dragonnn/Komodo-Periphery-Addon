# Maintaining the app

Run the following checks from the repository root with Docker and ShellCheck installed.

```sh
shellcheck komodo-periphery/rootfs/run.sh scripts/update-periphery.sh tests/smoke.sh
docker build -t komodo-ha:local-test komodo-periphery
tests/smoke.sh
```

The tests use disposable keys, an isolated container and no host Docker socket. They exercise inbound TLS, identity reuse, option parsing and outbound startup. They do not enroll a server or deploy stacks.

For release testing, use a test Home Assistant instance with protection mode off. Check the Core connection and health status, compare CPU, RAM, swap and disk totals to the host, then verify traffic changes over two samples. Check process visibility, Docker statistics, Compose and persistence across restarts. Test both supported architectures when possible.

## Updating Periphery

The **Check Periphery releases** workflow runs weekly or manually. It proposes a stable v2 image, the matching Home Assistant version and a changelog entry in one PR. It skips existing PRs for the same tag. Dependabot tracks GitHub Actions.

On a fork, enable GitHub Actions and the scheduled workflow. Under **Settings → Actions → General → Workflow permissions**, allow Actions to create pull requests. GitHub may require approval for CI on generated PRs. Review the [upstream release notes](https://github.com/moghtech/komodo/releases) and test before merging. Changes to the app version on the default branch can trigger Home Assistant automatic updates.

For a manual update, run `scripts/update-periphery.sh v2.X.Y` with a real release tag. The script expects matching versions. If an app-only release has moved them apart, review and update both files manually. Keep the slug and repository URL stable to retain existing app data.

# Maintaining the personal fork

The `personal` branch starts at [upstream v0.2.13](https://github.com/s1dashu/quiet-md/tree/v0.2.13) (`6094e9d17cee61f70576e63609eb7d0be62962a9`). It retains this version's end-to-end encryption support. The fork's `main` branch is a snapshot from when the fork was created. Fetch current upstream changes directly from `s1dashu/quiet-md`.

## Cloudflare deployment

In Ghana, Quiet selects the Africa hint (`afr`). Durable Objects supports it. D1 and R2 accept a smaller set of hints. This fork keeps the Durable Objects preference and omits unsupported hints from the D1 and R2 creation requests, letting Cloudflare choose placement. The same fallback applies to `sam` and `me`. Hints do not guarantee residency.

The regression tests inspect the outgoing request bodies using a simulated Cloudflare API. For live verification, use a separate test deployment and a disposable folder. Check that a second device can decrypt and sync an edit in both directions. Keep API tokens, pairing links, recovery codes and note contents out of Git and test logs.

## Reviewing updates

Configure the upstream remote once in a fresh clone, then review changes on a topic branch.

```sh
git remote add upstream https://github.com/s1dashu/quiet-md.git
git remote set-url --push upstream DISABLED
git config remote.pushDefault origin
```

```sh
git switch personal
git pull --ff-only origin personal
git fetch upstream main --tags
git log --oneline --no-merges personal..upstream/main
git switch -c review/upstream-fixes
```

Review fixes individually, including their dependencies. Use `git cherry-pick -x` with each reviewed commit. Avoid merging upstream wholesale. Review changes to encryption, recovery, the sync protocol, the bundled Worker, update signing, telemetry and file formats together. In particular, [upstream's 0.2.14 migration](https://github.com/s1dashu/quiet-md/blob/3fccc8a4e717c1aba83f73a5ade559b6fe79f073/docs/design/cloud-e2ee-removal.md) can turn encrypted folders into ordinary synced folders.

## Local checks

Run from the repository root with a temporary library and cloud state.

```sh
export QUIET_MD_HOME="$(mktemp -d)"
export QUIET_CLOUD_HOME="$(mktemp -d)"
export DO_NOT_TRACK=1
cargo clippy --locked -p fdl_core --all-targets -- -D warnings
cargo test --locked -p fdl_core --lib
scripts/check.sh --base origin/personal
```

Use `v0.2.13` as the check base to include every change in this fork. Run `scripts/check.sh --full` before a release.

## Before using real notes

- Keep an independent backup. Verify the encryption status of each folder and test recovery with disposable data. Self-hosting alone does not enable end-to-end encryption.
- This branch still includes upstream's updater, usage counting and crash reporting. Use `DO_NOT_TRACK=1` for local desktop and CLI runs. Before distributing a build, isolate its settings and update channel from the official app, review outbound traffic and replace the upstream branding and licensed icons described in the [license notes](../README.md#license).
- The download links in the upstream README install official builds. This repository publishes no installer of its own.

# Maintaining the personal fork

The `personal` branch starts at [upstream v0.2.13](https://github.com/s1dashu/quiet-md/tree/v0.2.13) (`6094e9d17cee61f70576e63609eb7d0be62962a9`). It retains this version's end-to-end encryption support. The fork's `main` branch is a snapshot from when the fork was created. Fetch current upstream changes directly from `s1dashu/quiet-md`.

## Install on a Mac

Build from `personal` with Rust, the macOS SDK and Swift installed. Quit Quiet Personal before upgrading. The build uses runtime Metal shaders and a local signature by default. Set `PERSONAL_SIGN_IDENTITY` to use an installed signing identity. The script makes no notarized package. After a rebuild macOS may ask to authorize Keychain access again.

```sh
scripts/personal-macos.sh
codesign --verify --deep --strict "/Applications/Quiet Personal.app"
quiet-personal --version
quiet-personal telemetry status
quiet-personal folders --json
```

The app is `/Applications/Quiet Personal.app`. The command is `~/.local/bin/quiet-personal`. The original app and its `quiet` command remain separate. The personal bundle has its own icon, identifier, Keychain services, preferences, caches and logs. A replaced personal bundle is backed up under `target/` until that directory is cleaned. Keep your own backups of the library and recovery code.

For Codex, install [the personal skill](../skills/quiet-personal/SKILL.md) into `~/.codex/skills/quiet-personal/SKILL.md`. Run `quiet-personal skill` to read this build's command guide. Avoid opening the same live folder in both apps. Start with a separate folder such as `~/Documents/Quiet Personal`.

## Cloudflare deployment

In Ghana, Quiet selects the Africa hint (`afr`). Durable Objects supports it. D1 and R2 accept a smaller set of hints. This fork keeps the Durable Objects preference and omits unsupported hints from the D1 and R2 creation requests, letting Cloudflare choose placement. The same fallback applies to `sam` and `me`. Hints do not guarantee residency.

Use a new, unused Worker name. On initial deployment the CLI connects the device and prints a secret link. Running deploy again can replace the server key. Use `quiet-personal sync upgrade-server` for subsequent updates after reviewing the embedded Worker and its bindings. The fork uses D1 and can store objects in Durable Objects without R2. Its default Worker name is `quiet-personal`. A new deployment sets `MODE=selfhost`, `E2EE=default` and an empty `ALLOWED_ORIGINS`. An upgrade preserves the existing bindings, so verify them separately on an older deployment.

To check an existing installation without rotating keys, use the following commands locally.

```sh
quiet-personal sync check
quiet-personal sync status
quiet-personal sync e2ee status
```

A server link grants server access. The separate recovery code grants access to encrypted content with that server access. Keep an independent offline copy of the code. Generating a new recovery code replaces the previous one.

The regression tests inspect the outgoing request bodies using a simulated Cloudflare API. For live verification, use a separate test deployment and a disposable folder. Check that a second device can decrypt and sync an edit in both directions. Keep API tokens, pairing links, recovery codes and note contents out of Git and test logs.

## Editor and library backports

These changes come from [Quiet upstream](https://github.com/s1dashu/quiet-md) through `45e293b3`. The short commit IDs identify the original changes for future reviews. The personal build keeps the 0.2.13 base and library format.

| Area | What to try on macOS | Upstream commits |
| --- | --- | --- |
| Multiple cursors | Press ⌘D repeatedly to select matching words, or Option-click to add a cursor. Type once to edit every selection. | `96efbd43` |
| Long documents | Type, split paragraphs and switch windows. The editor reuses unchanged layout and writes eligible DocxXML autosaves in the background. | `2b972e8a`, `d9eb4ef3`, `a3c34a48`, `d34ef7f2`, `580f92a2`, text and diagram work from `83553f55` |
| Pinned tabs | Open a link or a search result from a pinned tab. Its page stays put. ⌘-click or middle-click to open in the background. | `f8068a29`, `c24e5ead` |
| Wide tables | Hold Shift and turn the mouse wheel over a wide table to scroll sideways. | `822af9b2` |
| Editing fixes | Paste an image into an external Markdown file, delete a word in a field with Option-Delete, or Tab through controls with tooltips. Includes Markdown list and code fence fixes, caret animation and equation editor scrolling. | `afca9141`, `0f5ba77b`, `f7e8ce93`, `69c600cc`, `72cb682d`, `c717fc24` |
| Folder scans | Cache directories marked with `CACHEDIR.TAG` and files excluded by a Git worktree's common repository stay out of the list. | scanning changes from `bd568793` |
| Secondary font | In Settings → Appearance, choose a fallback for missing characters in document and code fonts. | `606339f5` |

Library scans still skip symbolic links. The update keeps the personal fork's encrypted sync requirement, network defaults and separate app identity. It includes no server deployment, encryption migration, AI context collection or image upload integration.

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

## Network and encryption review

This review covers the native macOS app, CLI and the bundled self-hosted Worker. It combines source inspection, local tests and a live two-profile sync exercise. Other platforms, third-party dependencies, the security of the OS and Cloudflare infrastructure were outside this review.

| Area | Behavior and limits |
| --- | --- |
| Reporting and updates | The desktop and CLI usage collectors and application crash uploader have been removed. Local diagnostic logs can include paths. The desktop updater and rollback are disabled in regular use. The offline signature test has its own test path. Apply reviewed fixes manually. |
| Network | Self-hosted sync contacts the selected Worker. Its connectivity check skips Google. Remote note images are off by default. Loading images, opening links, configuring a Git mirror, downloading a web panel, switching to a Quiet account or managing Cloudflare can contact external services. A Git mirror can expose decrypted history. No automatic web panel download occurs. |
| Server access | [The Worker](../cloud/api/src/index.ts) rejects creation of plaintext libraries in personal mode. An empty browser allowlist excludes upstream web access. Browser origin checks do not authenticate clients. Treat pairing codes, the server link and device sessions as credentials. |
| Encryption | [The client](../crates/core/src/remote/cloud/local.rs) checks self-hosted folders before sync. [Library keys](../crates/core/src/remote/cloud/e2ee/keys.rs) seal names, object contents and history using XChaCha20-Poly1305. A [signed log](../crates/core/src/remote/cloud/e2ee/log.rs) tracks devices. Revocation rotates keys for future data. A removed device may retain previously decrypted material. |
| Metadata | The service still handles network addresses, device identifiers and labels, app versions, timestamps, object sizes, references and usage totals. An operator can disrupt service or delete data. |
| Local data | The installed Mac profile stores device keys and session credentials in Keychain. The CLI test overrides `QUIET_MD_HOME` and `QUIET_CLOUD_HOME` can put test credentials on disk. Use them only in disposable, private directories. Local notes, exports and backups need their own protection. |

The live test used a disposable note and two isolated profiles on one Mac. The second profile saw a sealed library with no readable title before recovery. After recovery it read the note, edited it and synced the edit back. D1 recorded `enc=x1`, an empty name and sealed metadata. The test library was purged, the second device was revoked and the server refused its next request. Garbage collection can retain unreferenced encrypted objects during its grace period. A separate physical device and a full packet capture were outside this test.

## Local checks

Use isolated test profiles. Run the installed app's self-test with a fresh directory. It opens a test window and uses the clipboard briefly.

```sh
(
  export QUIET_MD_HOME="$(mktemp -d)" QUIET_CLOUD_HOME="$(mktemp -d)"
  cargo clippy --profile quick --locked -p fdl_core -p quiet_cli -p quiet_md --all-targets --features gpui_platform/runtime_shaders,embed-xiaolai -- -D warnings
  cargo test --profile quick --locked --no-fail-fast -p fdl_core -p quiet_cli -p quiet_md --features gpui_platform/runtime_shaders,embed-xiaolai
)
(cd cloud && npm ci && npm run typecheck && npm test && npm run build:selfhost)
"/Applications/Quiet Personal.app/Contents/MacOS/quiet_md" --self-test "$(mktemp -d)"
```

Review any diff to `cloud/selfhost/worker.js` and rebuild the app after changing that bundle. Before publishing binaries, review [the licensing notes](../README.md#license) and complete the release checks. The upstream download buttons install the official app.

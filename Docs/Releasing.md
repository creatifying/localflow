# Releasing LocalFlow

LocalFlow's source is public and MIT licensed. The current binary release is a **development prerelease**: ad-hoc signed, not Apple-notarized. Keep that distinction visible in release notes and download labels.

## Package a development build

```sh
./scripts/release.sh
```

This builds the current architecture, checks the signed bundle, and writes a ZIP and SHA-256 checksum under `dist/`. The archive includes the app and license notices. It excludes personal app-support data, audio, model caches, runtime installations, and credentials.

To choose an architecture explicitly:

```sh
BUILD_ARCH=arm64 ./scripts/release.sh
BUILD_ARCH=x86_64 ./scripts/release.sh
```

Prefer building and testing on the matching architecture. The workflow uses separate Apple Silicon and Intel runners.

## Version and tag

Before a new version:

1. Update `VERSION` and the `CFBundleVersion` build number in `build.sh`.
2. Update the release notes and relevant docs.
3. Run the native, bundle, and backend checks in [Building](Building.md).
4. Commit and let CI pass.
5. Create and push a matching tag:

```sh
git tag -a v1.2.2 -F Docs/ReleaseNotes.md
git push origin v1.2.2
```

Use the new version number for a future release; do not move an already published tag.

The tag workflow builds both architectures and creates an **unpublished draft prerelease**, with ZIPs and checksums. It won't overwrite a published release. Review the artifacts, notes, CI, and actual installation behavior before publishing the draft.

## Developer ID signing and notarization

A broad public Mac download should use your own Developer ID Application certificate, a secure timestamp, hardened runtime, and an Apple notarization ticket.

With the identity and a notarytool keychain profile already configured:

```sh
SIGNING_IDENTITY='Developer ID Application: Your Name (TEAMID)' \
NOTARIZE=1 NOTARY_PROFILE='your-keychain-profile' \
  ./scripts/release.sh
```

The script signs, submits the ZIP with `notarytool`, staples the ticket to the app, repackages it, and writes the final checksum. It does not publish to GitHub. This path hasn't been exercised with a real certificate/profile in this project yet.

Keep signing credentials in a keychain or an appropriately protected CI secret store. No certificate, password, private key, or notarization profile belongs in Git. The included GitHub workflow has no Apple credentials and only produces development builds.

Follow [Apple's notarization documentation](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) for account and signing setup.

## Before promoting a release

Check a clean Mac as well as the CI runners: first setup, permissions, hold/release recording, real insertion into another app, cancellation, clipboard restoration, login behavior, and idle/sleep behavior. CI can test the worker and native helpers but can't stand in for interactive microphone permission testing.

Keep the bundle ID stable. Stable Developer ID signing avoids the ad-hoc code-hash change on every local rebuild, although macOS can still require permission approval in some update situations.

Release notes should say what's changed, how to install, which architecture to download, what was tested, and what remains unfinished. Don't label development artifacts as notarized or production-certified.

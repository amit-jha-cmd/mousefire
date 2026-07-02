# Releasing MouseFire

MouseFire ships as a **Developer ID-signed, notarized, stapled** `.dmg` so users can
double-click, drag to Applications, and launch with no Gatekeeper warnings. Releases
are automated by [`.github/workflows/release.yml`](.github/workflows/release.yml),
triggered by pushing a `v*` tag. This doc covers both the automated path and how to
cut a release locally.

## One-time setup

### 1. Certificates and keys you need

- A **Developer ID Application** certificate (from an Apple Developer Program account).
  List what you have with `make identities`.
- An **App Store Connect API key** for notarization (App Store Connect → Users and
  Access → Integrations → App Store Connect API → generate a key with the *Developer*
  role). Download the `.p8` once and note its **Key ID** and **Issuer ID**.

### 2. Repository secrets (for CI releases)

Add these under **Settings → Secrets and variables → Actions**:

| Secret | How to produce it |
| --- | --- |
| `DEVELOPER_ID_CERT_P12` | Export your Developer ID Application cert + private key from Keychain Access as a `.p12`, then `base64 -i cert.p12 \| pbcopy`. |
| `DEVELOPER_ID_CERT_PASSWORD` | The password you set when exporting the `.p12`. |
| `DEVELOPER_ID_NAME` | The identity string, e.g. `Developer ID Application: Snehmit Business LLP (S23U2R9T38)`. |
| `NOTARY_KEY_P8` | `base64 -i AuthKey_XXXX.p8 \| pbcopy`. |
| `NOTARY_KEY_ID` | The API key's Key ID. |
| `NOTARY_ISSUER` | The API key's Issuer ID (a UUID). |

### 3. Local notarization credentials (for local releases)

Store the notary credentials once in your keychain:

```sh
xcrun notarytool store-credentials MouseFire \
    --apple-id you@example.com --team-id TEAMID \
    --password <app-specific-password>   # appleid.apple.com → Sign-In and Security
```

## Cut a release (automated — recommended)

1. Update `CHANGELOG.md`: move `## [Unreleased]` items under a new `## [x.y.z]` heading
   with today's date, and bump the compare/tag links at the bottom.
2. Bump `CFBundleShortVersionString` in `Resources/Info.plist` if you aren't relying on
   the tag (the workflow stamps the version from the tag anyway).
3. Commit, then tag and push:

   ```sh
   git commit -am "Release 0.1.0"
   git tag v0.1.0
   git push origin main v0.1.0
   ```

The **Release** workflow builds, signs, notarizes, staples, computes a SHA-256, and
publishes a GitHub Release with `MouseFire-0.1.0.dmg` attached.

## Cut a release (local)

With the keychain notary profile from step 3 above:

```sh
make release \
    DEVID="Developer ID Application: Your Name (TEAMID)" \
    NOTARY_PROFILE=MouseFire \
    MARKETING_VERSION=0.1.0 BUILD_NUMBER=1
```

This produces `dist/MouseFire-0.1.0.dmg` (signed, notarized, stapled) and a
`.sha256` alongside it. Verify before uploading:

```sh
xcrun stapler validate dist/MouseFire-0.1.0.dmg
spctl -a -t open --context context:primary-signature -vv dist/MouseFire-0.1.0.dmg
```

Then create the release manually:

```sh
gh release create v0.1.0 dist/MouseFire-0.1.0.dmg dist/MouseFire-0.1.0.dmg.sha256 \
    --title "MouseFire v0.1.0" --generate-notes
```

## Verifying a published build

Anyone can confirm a download is authentic:

```sh
shasum -a 256 -c MouseFire-0.1.0.dmg.sha256   # matches the published checksum
spctl -a -t open --context context:primary-signature -vv MouseFire-0.1.0.dmg  # accepted by Gatekeeper
```

# Releasing

A tag such as `v1.2.0` starts the [release workflow](../.github/workflows/release.yml). It builds signed APKs for each processor type and publishes a GitHub release with them.

## One-time setup: the signing key

Android only updates an app when the new APK is signed with the same key. **If you lose the key, users must uninstall, which erases their data.** Keep two copies somewhere safe, and never commit it.

```sh
keytool -genkeypair -v -keystore release.jks -keyalg RSA -keysize 4096 -validity 10000 -alias koin
base64 -i release.jks | gh secret set KEYSTORE_BASE64
gh secret set KEYSTORE_PASSWORD
gh secret set KEY_ALIAS --body koin
gh secret set KEY_PASSWORD
```

`keytool` may use one password for both the store and the key. Set both secrets to it in that case. The workflow stops if the secrets are missing.

To sign a local build, put the keystore in `android/` and create `android/key.properties`:

```properties
storeFile=release.jks
storePassword=...
keyAlias=koin
keyPassword=...
```

Both files are ignored by git.

## Each release

1. Set `version:` in `pubspec.yaml`, for example `1.2.0+3`. The number after `+` must go up every time.
2. Add the version to `CHANGELOG.md`.
3. Merge to `main`, then tag it:

```sh
git tag v1.2.0
git push origin v1.2.0
```

The tag must match the version in `pubspec.yaml`.

Anyone with a debug-signed copy installed must export a backup, uninstall, install the release and import the backup.

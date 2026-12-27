# Releasing

Every push to `main` runs the [workflow](../.github/workflows/ci.yml). It analyses the code, builds Android APKs and an unsigned iOS IPA, and publishes them as a GitHub release. Pull requests build the same files without releasing them.

The version is the major and minor number from `pubspec.yaml` followed by the workflow run number, for example `1.0.57`. To start a new series, change `version:` in `pubspec.yaml`.

## Signing key

Android only updates an app when the new APK is signed with the same key. Store yours as a repository secret, and keep a copy somewhere safe. **If you lose it, users must uninstall, which erases their data.**

```sh
base64 -i ~/.android/debug.keystore | gh secret set ANDROID_KEYSTORE_BASE64
```

This is the key your own computer signs with, so releases update the copies you installed from it.

To use a new key instead, create it in the same format, then store that file:

```sh
keytool -genkeypair -v -keystore release.keystore -keyalg RSA -keysize 4096 -validity 10000 \
  -alias androiddebugkey -storepass android -keypass android -dname "CN=Koin"
base64 -i release.keystore | gh secret set ANDROID_KEYSTORE_BASE64
```

The passwords are the Android debug defaults, so the file itself is the secret. Never commit it.

### Without the secret

The build still runs, signed with a temporary key that differs every time. The release is marked as a pre-release, and it cannot update an installed copy.

## Version numbers on your own phone

A local build has a lower version number than a released one, so Android refuses to install it over a release. Pass a higher `--build-number` to `flutter build apk` if you need to.

# Notoryx New Jersey

Android-only MeshCore companion client in the NOTORYX family. Loud Jersey voice, real companion-radio BLE, Garden State exits, and a map of nodes.

Display name lives in one Dart constant, [`lib/app_identity.dart`](lib/app_identity.dart) (`AppIdentity.displayName`), and the matching Android label in [`android/app/src/main/res/values/strings.xml`](android/app/src/main/res/values/strings.xml).

This is an independent app. It is not official MeshCore firmware or an official MeshCore client.

## What it does

- Scan and connect to a MeshCore companion radio over BLE (Nordic UART)
- Contacts / nodes, including adverts
- Direct messages and channel messages, send and receive, saved on the phone per radio
- Delivery status for direct messages
- Node flood / local adverts
- Basic device info and settings (name, TX power, clock, battery, radio params)
- Map of nodes that advertise a position
- Nearest Garden State Parkway and NJ Turnpike exit from a bundled dataset
- Full Jersey vs Tone it down, and Pork Roll vs Taylor Ham wording

## Build

Needs Flutter stable and an Android SDK.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Debug APK: `build/app/outputs/flutter-apk/app-debug.apk`

## Sideload

1. Enable developer options and USB debugging, or copy the APK to the phone.
2. Allow installs from the file manager / `adb`.
3. Install:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

4. Open **Notoryx New Jersey**, grant Bluetooth (Android 12+: Scan and Connect; older Android: location), and scan for the companion radio.
5. Location is requested separately for the map and “what exit?”

## Release APKs

Public APKs belong on [Notoryx-New-Jersey-Releases](https://github.com/notoryxappdev/Notoryx-New-Jersey-Releases). Do not publish the first release until John approves it.

### Signing secrets

Create a keystore, then add these GitHub Actions secrets on **this** source repo:

| Secret | Purpose |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64 of the `.keystore` / `.jks` file |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Key alias |
| `ANDROID_KEY_PASSWORD` | Key password |
| `RELEASES_REPO_TOKEN` | PAT (or fine-grained token) with **Contents: Read and write** on `notoryxappdev/Notoryx-New-Jersey-Releases` |

Local `android/key.properties`:

```
storeFile=release.keystore
storePassword=...
keyAlias=...
keyPassword=...
```

A release build without a keystore fails unless `NOTORYX_ALLOW_DEBUG_SIGNED_RELEASE=true`.

```bash
# signed if key.properties exists
./scripts/build_release_apk.sh

# debug-signed test APK
NOTORYX_ALLOW_DEBUG_SIGNED_RELEASE=true ./scripts/build_release_apk.sh
```

### Publish (manual)

GitHub Actions workflow **Release APK** is `workflow_dispatch` only. Leave **publish** unchecked to only build an artifact. Check **publish** only after approval.

```bash
RELEASES_REPO_TOKEN=... ./scripts/publish_release.sh v1.0.0
```

The default `GITHUB_TOKEN` on this repo cannot write the other repository. Use `RELEASES_REPO_TOKEN`.

## Protocol credit

BLE framing and parsers are ported from MIT-licensed [notoryx-core](https://github.com/notoryxappdev/notoryx-core) and the public [MeshCore companion protocol](https://github.com/meshcore-dev/MeshCore/blob/main/docs/companion_protocol.md). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

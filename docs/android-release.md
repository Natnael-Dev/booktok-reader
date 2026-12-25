# Android release builds

Debug builds use Android's development key and need no setup. Release builds are
signed only when all four of these environment variables are set:

| Variable | Value |
| --- | --- |
| `BOOKTOK_KEYSTORE_PATH` | Path to the keystore |
| `BOOKTOK_KEYSTORE_PASSWORD` | Keystore password |
| `BOOKTOK_KEY_ALIAS` | Key alias |
| `BOOKTOK_KEY_PASSWORD` | Key password |

If only some are set, the build stops. If none are set, `flutter build apk --release`
makes an unsigned APK, which is useful for checking that the code compiles but
cannot be installed.

Keep the keystore and its passwords outside the repository. See Flutter's
[signing guide](https://docs.flutter.dev/deployment/android#sign-the-app) for how to create one.

## Before publishing an APK

1. Check the certificate with `apksigner verify --print-certs`. Android only
   installs an update signed with the same key as the installed app.
2. Install it over an existing copy with real data and check that the library is still there.
3. A debug install cannot be updated to a release build. Export a backup in the app
   first, then import it after installing the release.

## Download link on the site

Build the site with `VITE_BOOKTOK_APK_URL` set to the public HTTPS address of the
signed APK. Without it, the page says the Android release is in preparation.

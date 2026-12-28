# TripLedger mobile app

A Flutter app for iOS and Android. A group on a trip records shared expenses,
each with a photo as proof, and sees who owes whom.

By default it runs on sample data: nothing is sent to a server, and changes are
forgotten when the app closes. It can also use the real backend.

## Set up

You need Flutter 3.50 or later, Xcode for iOS, and the Android SDK for Android.

```sh
cd mobile
flutter pub get
flutter doctor -v
```

## Run

```sh
flutter devices
flutter run -d <device id>
```

Sample accounts are `kshitiz@example.com`, `sagar@example.com`,
`rahul@example.com`, `aman@example.com` and `mohit@example.com`. The password
is `travel123`. Kshitiz is the admin of the Manali trip. You can also sign in
with an emailed code: with sample data nothing is sent, and the code is always
`042137`.

### With the real backend

Start the backend first (see [the main README](../README.md#run-everything)),
then:

```sh
flutter run --dart-define=DATA_SOURCE=api --dart-define=API_URL=http://127.0.0.1:5055/api/v1
```

**Android emulator:** run `adb reverse tcp:5055 tcp:5055` first, each time the
emulator starts.

### A real phone

The phone and the computer must be on the same Wi-Fi.

1. Find the computer's address: `ipconfig getifaddr en0` on a Mac, `ipconfig` on
   Windows, or `hostname -I` on Linux. The steps below use `192.168.1.20`.
2. In `backend/.env`, set `HOST=0.0.0.0` and
   `API_BASE_URL=http://192.168.1.20:5055`, then restart the backend. Anyone on
   the same Wi-Fi can now reach it, so use a network you trust.
3. Open `http://192.168.1.20:5055/api/v1/health` in the phone's browser. If it
   doesn't load, check the Wi-Fi and the computer's firewall.
4. **Android:** build an APK, then copy it to the phone and open it.

   ```sh
   flutter build apk --release --split-per-abi --target-platform android-arm64 --dart-define=DATA_SOURCE=api --dart-define=API_URL=http://192.168.1.20:5055/api/v1
   ```

   The file is `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`.
5. **iPhone** (Mac only): open `ios/Runner.xcworkspace` in Xcode. Under **Runner >
   Signing & Capabilities**, choose your own team and a bundle identifier nobody
   else uses. Turn on Developer Mode on the iPhone, connect it with a cable, then:

   ```sh
   flutter run --release --dart-define=DATA_SOURCE=api --dart-define=API_URL=http://192.168.1.20:5055/api/v1
   ```

   With a free Apple account the app stops opening after 7 days. Install it again.

If the computer's address changes, repeat these steps. A public release needs
`https`.

**Emailed sign-in codes:** with the backend's `EMAIL_DRIVER=file`, nothing is
sent. Read the code from the newest `.eml` file in the backend's
`EMAIL_OUTBOX_DIR`.

On an iOS simulator there is no camera, so choose **Gallery** when you add a
photo.

## Test

```sh
dart format .
flutter analyze
flutter test
flutter test integration_test/journey_test.dart -d <device id>
flutter test integration_test/code_sign_in_test.dart -d <device id>

# Against a seeded test backend. These write data.
# Set RATE_LIMIT_ENABLED=false in backend/.env first, because they sign in often.
# Add OUTBOX=<the backend's EMAIL_OUTBOX_DIR> to test emailed codes too.
BACKEND_URL=http://127.0.0.1:5055/api/v1 flutter test test/live
flutter test integration_test/api_journey_test.dart -d <device id> \
  --dart-define=API_URL=http://127.0.0.1:5055/api/v1
```

`test/dev/gallery_test.dart` opens every screen in every state at 320 and 390 px,
in light and dark, and at 200% text. It checks that everything fits, and that
touch areas, labels and contrast are good enough. To save pictures of all of
them:

```sh
SHOTS=/tmp/shots flutter test test/dev/gallery_test.dart
```

## Gallery

Debug builds only. Open **Profile**, then **Open gallery**. It lists every
screen and state, including features that are switched off. The buttons at the
top change the theme and text size.

**Sample data**, at the top of the gallery, makes the app behave as if it were
offline or the server were failing. It also opens the password reset link,
because no message is really sent.

## Settings at build time

| Setting | Default | Use |
|---|---|---|
| `--dart-define=DATA_SOURCE=` | `fake` | `fake` for sample data, `api` for the backend |
| `--dart-define=API_URL=` | `http://127.0.0.1:5000/api/v1` | The backend's address |
| `--dart-define=MAP_TILES=` | OpenStreetMap | Address of the map pictures. The public server is only for light use, so choose a provider before release. |

Features without a backend are switched in
`lib/core/config/feature_flags.dart`.

## Where things are

```text
lib/app/        App, routes, bottom bar, and the choice of data source
lib/core/       Theme, money, dates, errors, camera, location and sharing
lib/shared/     Widgets used by two or more features
lib/features/   One folder per feature: data, logic and ui
lib/dev/        Sample data and the gallery
```

Screens talk to controllers in `logic`, and those talk to repository
interfaces in `data`. Money is always a whole number of paise.

`lib/app/data_source.dart` is the only place that chooses between the `fake_`
and `api_` repositories. [docs/API_GAPS.md](docs/API_GAPS.md) lists what the
backend still lacks.

## Change the name or app id

- **Name:** `lib/app/config.dart`, `android/app/src/main/AndroidManifest.xml`
  and `ios/Runner/Info.plist`
- **App id:** `lib/app/config.dart`, `android/app/build.gradle.kts` and the
  Xcode project

## After changing the logo

It is drawn in `lib/shared/widgets/app_logo.dart`. This makes the app icons again:

```sh
flutter test tool/make_app_icons.dart
```

## After changing a model

```sh
dart run build_runner build
```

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

Start the backend first (see `backend/README.md`), then:

```sh
flutter run --dart-define=DATA_SOURCE=api --dart-define=API_URL=http://127.0.0.1:5055/api/v1
```

- **macOS** often uses port 5000 for AirPlay, so 5055 is used here. Set the
  backend's `PORT` and `API_BASE_URL` to match.
- **Android emulator:** run `adb reverse tcp:5055 tcp:5055` first.
- **A real phone:** use the computer's network address in `API_URL`, `HOST` and
  `API_BASE_URL`. A release needs `https`.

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

## After changing a model

```sh
dart run build_runner build
```

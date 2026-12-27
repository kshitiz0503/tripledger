# Progress

For whoever continues this work. The brief is `../FRONTEND_AGENT_PROMPT.md`.
Last updated 27 Dec 2026.

## State

- All nine steps are written. `flutter analyze` reports no issues, and 253 tests
  pass. Six more run only against a live backend, and pass too.
- The app is connected to the real backend (`DATA_SOURCE=api`).

| | iPhone simulator | Android emulator |
|---|---|---|
| Main screens | Seen, before the pinned buttons were added | Login, queue, profile, home and add expense seen |
| Journey, sample data | Passed, before the pinned buttons | Passed |
| Journey, real backend | Passed, before the pinned buttons | Passed |

Sign-in with an emailed code (55, 56) was added after these device runs. It has
passed on the iPhone simulator with sample data and the real backend, but has
not been run on Android. Delivery to a real inbox has not been tested.

## Left to do

1. Run both journeys on the iPhone again, now that main buttons are pinned.
2. By hand: the location question and share sheet on both, and the photo picker
   on the iPhone. The Android picker works. Tests use stand-ins for these.
3. Section 11 of the brief, line by line, with evidence.
4. The app items in `API_GAPS.md`.
5. Sign in with an emailed code on Android, and once with a real inbox.

## Decisions

- **Trip photos** replace the brief's tinted panel, as the owner asked. An admin
  can choose one. Otherwise a built-in photo is picked in `lib/features/trips/logic/trip_cover.dart`. Their
  sources are in `assets/covers/SOURCES.md`.
- **Main buttons are pinned** to the bottom of the screen, as the owner asked.
  Use `PinnedFooter` for the main action of any new page.
- **Repayment plan:** both lists are sorted once and never again, as in the
  backend brief. Percent shares are rounded down, and the last person takes the
  rest.
- **₹ sign:** Instrument Sans and Spline Sans Mono do not have it, so it comes
  from the bundled Afacad Flux.
- **`material_ui`** replaces `flutter/material.dart`, which this Flutter version
  has deprecated.
- **`permission_handler` is not used.** It needs Android SDK 37, which is not
  installed. `geolocator` opens the phone's settings instead.
- **`image`** is added to turn PNG screenshots into JPEG.
- **Android NDK 27.1** is set for all modules, because it is already installed.
  Without this, Gradle downloads another one of several GB.
- **Android camera:** no camera permission is declared, so the phone's own camera
  app opens without asking.
- **Offline queue** holds new expenses and edits. With the API it is a JSON
  file and a photo folder for each user, not a database: it is a short list.
- **Create trip:** the invite link is made after the trip exists, on its own
  page, because the API needs a trip first.
- **"Join with an invite"** on Home accepts a pasted link or code, because links
  do not open the app yet.
- **Emailed sign-in code** is a second way to sign in, on the same card as the
  password. The password stays the default. A new code can be asked for after 60
  seconds, because the backend silently ignores earlier requests.
- **Forgot password** sits under the password field, not beside its label, to
  give it a 48 px touch area.

## Known problems

- Push notifications: the setting is saved, but nothing registers the phone.
- The map uses the public OpenStreetMap server. Choose a provider before release.
- The app icon and launch screen are still Flutter's.
- On Android, a photo is lost if the system closes the app while the camera is
  open.

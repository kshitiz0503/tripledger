# Gaps between the app and the backend

Checked on 28 Dec 2026 against `API.md` and the code in `backend/src`.

- **Backend** lists what the API must change or add.
- **App** lists what `mobile/` must still do.
- **Decisions** need an answer from the project owner.

Screens for features marked **off** are built but hidden, in
`lib/core/config/feature_flags.dart`. They can be seen in the gallery.

## Backend: fixed

B1 (photos on someone else's expense), B2 (limits per user), B3 (settling after
someone leaves) and B6 (changing only the payer) are fixed. So are 36 confirm
and 37 dispute, 38 comments, 39 history, B5 (`tz` in date filters) and B16
(trip photos), and 55 and 56, signing in with an emailed code. The app was run against all of these except B2 and B6. B2 and B6 were
checked by reading the code.

B4 is fixed: archived trips are read only. 48 to 50 notifications, 57 muting a
trip and 58 the unread count are built, and the app uses them.

## Backend: still to fix

| # | Problem | Fix |
|---|---|---|
| B17 | Sending a comment again after a lost answer adds it twice, with two notifications | A `clientId` on comments, as expenses have |

## Backend: planned, not built yet

The app hides these while it is connected to the API. When an endpoint is
ready, remove its line from `FeatureFlags.currentApi` in
`lib/core/config/feature_flags.dart`.

| Endpoints | Hidden in the app until then | Phase |
|---|---|---|
| 5, 6 password reset | "Forgot password" | 2 |
| 51, 52 devices | Push messages | 2 |
| 46 report export | PDF and Excel | 2 |

The phone does the work of 35 (duplicate check) and 47 (map) itself for now, by
reading the expense list. A trip with very many expenses would be slower.

The app expects each history entry as `id`, `action`, `actor { id, name }`,
`changes`, `reason`, `comment` and `createdAt`.

## Backend: needed before a store release

| # | Missing | Suggested |
|---|---|---|
| B7 | **Delete my account.** Apple and Google require it for apps where people create an account. App screen: off. | `DELETE /users/me` with `{ "password" }`. Keep past shares, and remove the name and contact details. |
| B8 | **Links that open the app**, for invites and password reset | Publish `apple-app-site-association` and `assetlinks.json` on `APP_DOMAIN`. The app needs work too: see A4. |
| B9 | **Apple and Google sign-in**, if wanted. App buttons: off. | `POST /auth/apple` and `/auth/google` with `{ "idToken" }`. Offering Google may mean Apple requires its own sign-in too. |

## Backend: small additions that save work

| # | Screen | Add |
|---|---|---|
| B10 | Home sends five requests for each trip | `myNet`, `confirmedCount`, `pendingCount`, `disputedCount` and a short `members` list in `GET /trips` |
| B11 | Every thumbnail needs its own request for a link | A signed `url` in each expense's `attachments`, ideally to a small version |
| B12 | Editing a percent split shows percents worked out from the shares, so 33.33% can come back slightly different | `percent` for each participant |
| B13 | Repayment history cannot say why something was cancelled | Send the stored `cancelReason`. The app already shows it. |
| B14 | The timeline sends five requests for the counts on its status chips | `statusCounts` in the list's `meta` |
| B15 | An archived trip cannot be opened again | `POST /trips/:tripId/restore` |

## Backend: designed, not in the API

Off in the app. Build only if wanted.

| Feature | Suggested |
|---|---|
| Email verification | `POST /auth/verify-email` with `{ "code" }`, and `/resend` |
| Confirm or dispute a repayment, with a receipt photo | `POST /settlements/:id/confirm` and `/dispute`, and `attachmentIds` when recording |
| Payment reminder | `POST /trips/:tripId/reminders` with `{ "userId" }`, at most one a day |
| Separate notification and privacy settings | More fields in `preferences` |
| Decline an invite, or ask for a new one | `POST /invites/:code/decline` and `/request` |

## App: still to do

| # | Work | Notes |
|---|---|---|
| A4 | **Open invite and reset links in the app** | Needs B8. Until then Home has "Join with an invite", for pasting a link or code. |
| A5 | **Push messages**, and the number on the app icon | Needs endpoints 51 and 52, and a Firebase project. iPhone also needs a paid Apple account. Until then the app checks every 30 seconds while it is open. |
| A6 | **Edit the place and time of an expense** | The backend accepts both. The app does not offer it, because `API.md` does not mention it. |
| A8 | **Map pictures on old phones** | The map uses OpenFreeMap. Phones that cannot show it fall back to the public OpenStreetMap server, which is only for light use. |
| A9 | **Recover a photo** if Android closes the app while the camera is open | The photo has to be taken again now |

## App: done on 27 Dec 2026

- Connected to the API, tested with `test/live/backend_test.dart`
- People stay signed in, with the tokens in secure storage
- The offline queue is saved on the phone, with its photos

- Repayments use `recordedAt` and have no `tripId`
- Photo changes in the history are lists of ids, now shown as a number of photos
- The first history entry has changes "from nothing", which are no longer shown
- "Check the highlighted fields" now names the problem when no field shows it
- A person without a name shows as "Former member"
- The invite page shows the newest link, whatever order the server uses

## Decisions

| # | Question | Recommended |
|---|---|---|
| D3 | Is Apple or Google sign-in wanted for the first release? | No. Email and phone are enough, and it avoids extra store rules. |

# Implementation brief: TripLedger mobile app (Flutter)

Build the iOS and Android app for the Trip Expense & Proof Tracker in **Flutter**, from the finished Stitch mockups.

Another agent is building the backend at the same time, so **you will not call a real API yet**. Every screen runs on fake data that has exactly the same shape as `API.md`. Connecting to the real backend is a separate job later, and it must need no changes to any screen.

**Your folder:** `./mobile/` (create it).
**Do not change:** `backend/`, `API.md`, `PLAN.md`, `BACKEND_AGENT_PROMPT.md`, `stitch_trip_expense_tracker_app/`. Another agent is working in `backend/`.

---

## 1. Read first

| File | Use it for |
|---|---|
| `stitch_trip_expense_tracker_app/trip_expense_proof_tracker_design_system.md` | Colours, type, spacing, corners, motion, wording |
| `stitch_trip_expense_tracker_app/<screen>/screen.png` | How each screen looks |
| `stitch_trip_expense_tracker_app/<screen>/code.html` | Exact values, and states the image does not show |
| `API.md` | Data shapes, rules, permissions, error codes |
| `trip-expense-wireframe.html` | How the flow behaves, and the sample data in `seed()` |

**When they disagree:** the Stitch files decide how it **looks**. `API.md` decides how it **behaves**. Section 5 already settles the conflicts we know about.

`API.md` mentions React Native in places. Ignore that: the app is Flutter.

---

## 2. Before writing code

1. **Location.** If this project is inside an iCloud-synced folder, such as a synced Desktop or Documents, **stop and ask me to move it**. iCloud has already made the backend's tests hang, and it breaks iOS builds.
2. **Disk space.** If less than 20 GB is free, stop and tell me.
3. **Flutter.** It is not installed on this Mac. Install the current stable version, run `flutter doctor -v`, and fix what it reports. Xcode 26, CocoaPods, Android Studio and an Android SDK are present, but the Android command-line tools may be missing.
4. **Show me a short plan**, then start.

Tell me before any step that needs my password, my Apple ID or a licence I must accept.

---

## 3. Technology

| Need | Use |
|---|---|
| State | `flutter_riverpod` |
| Navigation | `go_router`, with a shell route for the bottom bar |
| JSON models | `json_serializable` with immutable classes |
| Formatting | `intl` |
| Photos | `image_picker` for camera and gallery |
| Location | `geolocator`, once per expense, foreground only |
| Opening settings | `permission_handler` |
| Invite QR and sharing | `qr_flutter`, `share_plus` |
| Map | `flutter_map`, with the tile address in config and OpenStreetMap credit shown |
| Tests | `flutter_test`, `integration_test` |

Check each package's current version and documentation before using it. Do not add others without a clear reason. `dio`, `flutter_secure_storage` and a local database arrive with integration, not now.

---

## 4. File structure

Grouped by feature, so a new feature is a new folder.

```text
mobile/
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart                 MaterialApp, themes
│   │   ├── router.dart              Every route
│   │   ├── app_shell.dart           Bottom navigation
│   │   └── config.dart              App name, data source, feature switches
│   │
│   ├── core/
│   │   ├── theme/                   Colour, type, spacing and corner tokens; light and dark themes
│   │   ├── money/                   Paise value, formatting, input parsing
│   │   ├── errors/                  AppException, one per API.md error code
│   │   ├── dates/                   Date formatting
│   │   └── services/                Camera, location and share, each behind an interface
│   │
│   ├── shared/widgets/              Used by two or more features
│   │   app_button, app_text_field, app_card, status_badge, member_avatar,
│   │   money_text, expense_row, empty_state, error_state, loading_state,
│   │   confirm_sheet, screen_header, photo_thumbnail
│   │
│   ├── features/
│   │   ├── auth/
│   │   ├── trips/
│   │   ├── members/                 Members and invites
│   │   ├── expenses/
│   │   │   ├── data/
│   │   │   │   ├── models/          Match API.md exactly
│   │   │   │   ├── expense_repository.dart         Interface
│   │   │   │   └── fake_expense_repository.dart    Used now
│   │   │   ├── logic/               Riverpod controllers and split calculations
│   │   │   └── ui/
│   │   │       ├── screens/
│   │   │       └── widgets/         Used only by this feature
│   │   ├── balances/                Balances and settlements
│   │   ├── reports/
│   │   ├── map/
│   │   ├── notifications/
│   │   ├── sync/                    Offline queue
│   │   └── profile/
│   │
│   └── dev/
│       ├── fake_store.dart          One in-memory store shared by all fake repositories
│       ├── seed.dart                The Manali sample trip
│       └── gallery/                 Every screen in every state (debug builds only)
│
├── assets/fonts/
├── docs/API_GAPS.md                 What the design needs and the API lacks
├── test/                            Mirrors lib/
└── integration_test/
```

### Rules

1. **Direction:** `ui` → `logic` → repository interface. Widgets never touch a repository directly.
2. **Swappable data.** Choose fake or real in one place, with `--dart-define=DATA_SOURCE=fake`. At integration we add `api_expense_repository.dart` beside the fake one, and no screen changes.
3. **Write it once.** If something appears in two features, move it to `shared/` or `core/`. Never copy a widget.
4. **No raw values in screens.** Colours, sizes, spacing and corners come from the theme.
5. **Small files.** Split a screen when it passes about 250 lines.
6. **Text in one place per feature**, so other languages can be added later.

---

## 5. Where the mockups and the API disagree

These decisions are final for this build. Do not silently follow the mockup.

### Change

| Mockup shows | Build this |
|---|---|
| Dollars, yen, euros | **Indian rupees only**: `₹1,00,000`. Show the currency, but not as a choice. |
| Kyoto trip, Maya, Liam | The Manali sample trip in section 7 |
| "Added by" can be selected | **Read only: always the logged-in user.** Only "Paid by" can be chosen. |
| Add expense has no category or payment method | Add both. The API requires them. |
| Equal and custom split | Add **Percent**. Unticking a person leaves them out. |
| Receipt proof can be switched off | Always required. Show it as a fact, not a switch. |
| Invite by email or handle | Share a link or QR code, or add people from earlier trips |
| Pending email invites | Active invite links, with **Revoke** |
| "Confirm proof" for anyone | "Confirm payment", **shown to the payer only** |
| Dispute reason "Blurry proof" | API reasons: wrong amount, I did not pay, duplicate, something else. "Something else" needs a comment. |
| "Resolve ($74.50)" button | Edit the expense, or the payer confirms it |
| Bank transfer / Zelle | UPI, cash, card |
| Delete trip permanently | **Archive trip**. Nothing is erased. |
| Cannot leave with an unpaid balance | Allowed, after a warning that the balance stays |
| Export CSV | Export Excel, next to PDF |
| "Immutable", SHA-256, "100% proofed", "Verified" evidence | Remove. Photos, GPS and time are supporting context, not guaranteed proof. |
| Expense numbers such as `#EXP-2048` | Remove. The API has none. |
| Trip cover photos | A simple tinted panel with an icon. The API has no cover image. |
| Email address on login | "Email or phone" |

### Demo controls: do not ship

"Live list / Empty state", "Reset form / Success", "Toggle state", "Valid invite / Expired" and the camera state tabs only let a designer switch views. Build every one of those **states**, trigger them from real conditions, and show them in the gallery.

### No backend support: build, but switch off

Build the screen or section, keep it off with a feature switch, and show it only in the gallery:

- Email verification
- Apple and Google sign-in
- Confirming or disputing a settlement, and attaching a transfer receipt
- Send reminder
- Separate notification types, GPS sharing and email masking switches (the API has one push setting and one location setting)
- Decline an invite, and request a new one
- Delete account

### Needed, but missing from the mockups

Design these in the same style:

- Edit expense, with a reason when the amount or payer changes
- Delete expense, with a reason
- Possible duplicate warning before saving
- Timeline search and filters: person, date, category, payment method, status
- Add a comment
- Change password, and set a new password after a reset
- Cancel a recorded repayment, with a reason
- Status **Recorded**, plus "Edited" and "Deleted" labels

### Record the gaps

Write each missing item in `docs/API_GAPS.md` with the screen, the data needed and a suggested endpoint or field. Include at least:

- `GET /trips` has no `myNet` or pending and disputed counts, which the home screen shows
- Delete account. **Apple and Google both require this** for apps where people create an account.
- Apple may require another privacy-friendly sign-in option if Google sign-in is offered

---

## 6. Screens

Paths are inside `stitch_trip_expense_tracker_app/`. Numbers are endpoints in `API.md`.

| Feature | Mockup folder | Data from |
|---|---|---|
| auth | `login_registration` | 1, 2 |
| auth | `forgot_password_reset` | 5, 6 |
| auth | `email_verification` | None, switched off |
| trips | `home_dashboard` | 13, 11, 48 |
| trips | `create_trip_invite_members` | 12, 21, 10, 18 |
| trips | `trip_dashboard` | 14, 40 |
| trips | `trip_settings` | 15, 16, 20 |
| members | `trip_members_management` | 17, 19, 20, 22, 23 |
| members | `trip_invitation` | 24, 25 |
| expenses | `add_expense` | 26, 30, 35, 54 |
| expenses | `capture_or_upload_receipt` | 26 |
| expenses | `select_payer_recorder` | 17 |
| expenses | `expense_splitting` | Calculated on the phone |
| expenses | `expense_timeline` | 31 |
| expenses | `expense_details` | 32, 27, 36, 38 |
| expenses | `expense_dispute_resolution` | 37 |
| expenses | `expense_audit_history` | 39 |
| balances | `member_balances` | 40, 41 |
| balances | `settlement` | 42 |
| balances | `settlement_history` | 43, 44 |
| reports | `trip_reports_export` | 45, 46 |
| map | `expense_map` | 47 |
| notifications | `notifications` | 48, 49, 50 |
| sync | `offline_sync_queue` | Kept on the phone |
| profile | `profile_settings` | 7, 8, 4 |
| profile | `account_privacy` | 8 |

**Bottom bar:** Home, Expenses, Add (raised, centre), Balances, Profile. Expenses, Add and Balances use the trip opened most recently. If there is none, ask the user to choose or create one.

Every screen that loads data handles **loading, empty, error with retry, and content**.

---

## 7. Fake data

All fake repositories share one in-memory store, so an expense added in Add appears in the timeline, trip total, balances and reports. Give each call a short delay (off in tests), and add a way to trigger failures.

**Logged-in user:** Kshitiz, the admin. **Trip:** Manali Trip 2026, 26 to 29 Dec 2026. All five expenses are split equally between Kshitiz, Sagar, Rahul, Aman and Mohit.

| Expense | Amount | Paid by | Added by | Status |
|---|---|---|---|---|
| Hotel booking | ₹5,000 | Kshitiz | Rahul | Pending |
| Breakfast | ₹600 | Sagar | Sagar | Confirmed |
| Petrol | ₹1,200 | Rahul | Rahul | Confirmed |
| Paragliding | ₹2,500 | Aman | Aman | Confirmed |
| Dinner | ₹500 | Sagar | Kshitiz | Confirmed |

Hotel booking waits for Kshitiz, so the confirm flow can be shown. Take times, places and the Goa trip from `seed()` in the wireframe.

**These results must match exactly:** total ₹9,800. Kshitiz +₹3,040, Sagar -₹860, Rahul -₹760, Aman +₹540, Mohit -₹1,960. Suggested repayments, in order: Mohit → Kshitiz ₹1,960, Sagar → Kshitiz ₹860, Rahul → Kshitiz ₹220, Rahul → Aman ₹540.

---

## 8. Rules that matter most

- **Money is a whole number of paise (`int`) everywhere.** Never use `double`, including when reading what the user typed.
- **Split preview follows `API.md` 3.5 exactly:** spare paise go to the first people in an equal split, and the last person takes the rounding in a percentage split. The server recalculates it and has the final say.
- **No proof, no save.** Adding an expense without a photo is impossible.
- **Location is asked for once, when adding an expense**, with the reason shown first. If refused, the user can type a place or continue without one.
- **Camera refused** still allows gallery, with a link to Settings.
- **Each new expense gets a UUID `clientId`** when the form opens, and keeps it on every retry.
- **Convert photos to JPEG** and shrink them to under 10 MB.
- **Hide actions the user's role does not allow**, using the permissions table in `API.md`.
- **Never print** passwords, tokens, locations or personal details to the console.

### Look and accessibility

- Match the mockups at 390 × 844, and also work at 320 wide, on large phones, and with text at 200%.
- Touch areas are at least 48 px. Icon-only buttons have labels for screen readers.
- Never show status by colour alone. Always include the word.
- Bundle the three fonts in `assets/fonts/` with their licences, so the app does not download them. Check that each weight really renders.
- Follow the system light or dark setting, using the design system's tokens.
- Respect safe areas, the keyboard, the Android back button and the iOS back swipe.

---

## 9. Build order

Finish each step, check it, then continue.

| Step | Build | Done when |
|---|---|---|
| 1 | Project, theme, fonts, router, shell, shared widgets, gallery | App opens on iOS and Android, and the gallery shows every shared widget |
| 2 | Money, split, balance and repayment calculations; fake store and seed | Tests match every number in section 7 |
| 3 | Login, register, reset | Wrong input shows clear messages |
| 4 | Home, create trip, invite, dashboard, members, settings | A new trip appears on Home |
| 5 | Add expense, proof, payer, split, location, duplicate warning | A new expense changes the total, and cannot be saved without a photo |
| 6 | Timeline, filters, details, edit, delete, confirm, dispute, comments, history | Every change appears in the history |
| 7 | Balances, settle up, settlement history, reports | Paying every suggestion leaves everyone at ₹0 |
| 8 | Notifications, map, offline queue, profile, privacy | All queue states can be seen in the gallery |
| 9 | Dark theme, large text, small phones, final comparison with mockups | Whole journey works on both platforms |

**After each step:**

1. Run `dart format`, `flutter analyze` and `flutter test`. Report the real output.
2. Run the app on an iOS simulator and an Android emulator, one at a time to save memory.
3. Take screenshots, compare them with the mockup `screen.png` files, and fix differences not listed in section 5.

If you could not run something, say so. "Should work" is not a result.

### Tests

- **Unit:** money, splits, balances, repayments. With many random values, shares always equal the total and balances always add up to 0.
- **Widget:** the main states of each screen, and role-based buttons
- **Journey:** log in → create trip → add expense with proof → timeline → balances → settle

---

## 10. How to work

1. One step at a time, with a short report after each.
2. If you find a conflict not covered in section 5, tell me and recommend an answer. Do not guess.
3. No unfinished buttons. If something is switched off, hide it.
4. Do not commit or push unless I ask.
5. Use `com.example.tripledger` as the app id for now, and "TripLedger" as the name, set in as few places as possible.

## 11. Finished when

- [ ] All 26 mockup screens are built, plus the missing ones in section 5
- [ ] Sample trip numbers match section 7 exactly
- [ ] `flutter analyze` is clean and all tests pass
- [ ] The whole journey works on an iOS simulator and an Android emulator
- [ ] No screen depends on fake data directly, so integration only adds API repositories
- [ ] `docs/API_GAPS.md` is complete
- [ ] `mobile/README.md` explains setup, running, testing, the gallery and switching data source

**Report at the end:** what you built, real test output, screenshots, the API gaps, and anything left out with the reason.

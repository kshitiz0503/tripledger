# Trip Expense & Proof Tracker: API specification

REST API for the mobile app, built with **Node.js, Express (JavaScript) and MongoDB**.
It covers every screen in the wireframe and all three phases of the proposal.

- [1. Conventions](#1-conventions)
- [2. All endpoints](#2-all-endpoints)
- [3. Endpoint details](#3-endpoint-details)
- [4. MongoDB collections](#4-mongodb-collections)
- [5. Which screen uses which endpoint](#5-which-screen-uses-which-endpoint)
- [6. Build order](#6-build-order)
- [7. Decisions to confirm](#7-decisions-to-confirm)

---

## 1. Conventions

| Topic | Rule |
|---|---|
| Base URL | `/api/v1`. Local: `http://localhost:5000/api/v1` |
| Format | JSON in and out. File uploads use `multipart/form-data`. |
| Auth | `Authorization: Bearer <accessToken>` on everything except endpoints marked **Public** |
| Ids | MongoDB ObjectId strings, returned as `id` |
| Money | **Whole numbers in paise.** ₹500 is `50000`. Never use decimals for money. |
| Dates | ISO 8601 in UTC, such as `2026-12-26T15:12:00.000Z`. The app converts to local time. Trip start and end are plain dates: `2026-12-26`. |
| Paging | `?page=1&limit=20`. The maximum limit is 100. |
| Current user | Always taken from the token. `addedBy` in a request body is ignored. |

### Success response

```json
{ "success": true, "data": { } }
```

Lists that support paging also return `meta`:

```json
{ "success": true, "data": [], "meta": { "page": 1, "limit": 20, "total": 37 } }
```

### Error response

```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Attach at least one photo as proof.",
    "fields": { "attachmentIds": "Required" }
  }
}
```

| Status | Code | When |
|---|---|---|
| 400 | `VALIDATION_ERROR` | A field is missing or invalid |
| 400 | `SPLIT_MISMATCH` | Shares do not add up to the amount, or to 100% |
| 400 | `REASON_REQUIRED` | Amount or payer changed, or an expense deleted, without a reason |
| 401 | `UNAUTHENTICATED` | Token is missing, invalid or expired |
| 403 | `FORBIDDEN` | Signed in, but the role does not allow this action |
| 404 | `NOT_FOUND` | Does not exist, **or the user is not a member of that trip** |
| 409 | `CONFLICT` | Email already registered, already a member, or an out-of-date version |
| 410 | `INVITE_EXPIRED` | Invite has expired or was revoked |
| 413 | `FILE_TOO_LARGE` | Photo is over 10 MB |
| 415 | `UNSUPPORTED_FILE` | Not a JPEG, PNG or WebP image. The app converts iPhone HEIC photos to JPEG before upload. |
| 429 | `RATE_LIMITED` | Too many requests |
| 500 | `SERVER_ERROR` | Unexpected error |

### Fixed values

| Field | Values |
|---|---|
| `category` | `food`, `stay`, `travel`, `activities`, `other` |
| `paymentMethod` | `upi`, `cash`, `card` |
| `splitMethod` | `equal`, `amount`, `percent` |
| expense `status` | `pending`, `confirmed`, `disputed`, `recorded` |
| member `role` | `admin`, `member` |
| attachment `source` | `camera`, `gallery` |
| location `source` | `gps`, `manual`, `none` |

`recorded` means the trip does not ask payers to confirm. "Edited" and "deleted" are flags (`isEdited`, `deletedAt`), not statuses, so an expense can be both edited and pending.

### Permissions

| Action | Who |
|---|---|
| View a trip, its expenses and its photos | Trip members only |
| Add an expense or comment | Any active member |
| Edit or delete an expense | Its recorder, its payer, or an admin |
| Confirm an expense | Its payer only |
| Dispute an expense | Its payer, anyone in the split, or an admin |
| Record a repayment | The person paying, the person receiving, or an admin |
| Change the trip, members, roles or invites | Admin |

---

## 2. All endpoints

Phase matches the proposal: **1** = MVP, **2** = reliability and trust, **3** = advanced.

### Auth

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 1 | POST | `/auth/register` | Create an account (**Public**) | 1 |
| 2 | POST | `/auth/login` | Log in (**Public**) | 1 |
| 3 | POST | `/auth/refresh` | Get a new access token (**Public**, needs refresh token) | 1 |
| 4 | POST | `/auth/logout` | End this session | 1 |
| 5 | POST | `/auth/forgot-password` | Send a reset link (**Public**) | 2 |
| 6 | POST | `/auth/reset-password` | Set a new password with the reset token (**Public**) | 2 |
| 55 | POST | `/auth/otp/request` | Email a one-time sign-in code (**Public**) | 1 |
| 56 | POST | `/auth/otp/verify` | Sign in with that code (**Public**) | 1 |

### Users

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 7 | GET | `/users/me` | My profile and preferences | 1 |
| 8 | PATCH | `/users/me` | Update my profile or preferences | 1 |
| 9 | PATCH | `/users/me/password` | Change my password | 1 |
| 10 | GET | `/users/me/contacts` | People from my earlier trips | 1 |
| 11 | GET | `/users/me/activity` | Recent expenses across my trips | 1 |

### Trips

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 12 | POST | `/trips` | Create a trip | 1 |
| 13 | GET | `/trips` | My trips, with totals | 1 |
| 14 | GET | `/trips/:tripId` | Trip dashboard | 1 |
| 15 | PATCH | `/trips/:tripId` | Edit the trip or its rules | 1 |
| 16 | DELETE | `/trips/:tripId` | Archive the trip | 1 |

### Members and invites

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 17 | GET | `/trips/:tripId/members` | List members | 1 |
| 18 | POST | `/trips/:tripId/members` | Add someone from an earlier trip | 1 |
| 19 | PATCH | `/trips/:tripId/members/:userId` | Change a role | 1 |
| 20 | DELETE | `/trips/:tripId/members/:userId` | Remove a member, or leave | 1 |
| 21 | POST | `/trips/:tripId/invites` | Create an invite link and QR value | 1 |
| 22 | GET | `/trips/:tripId/invites` | List active invites | 1 |
| 23 | DELETE | `/trips/:tripId/invites/:inviteId` | Revoke an invite | 1 |
| 24 | GET | `/invites/:code` | Preview a trip before joining (**Public**) | 1 |
| 25 | POST | `/invites/:code/accept` | Join the trip | 1 |

### Attachments (proof)

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 26 | POST | `/trips/:tripId/attachments` | Upload a photo before saving the expense | 1 |
| 27 | GET | `/attachments/:attachmentId/url` | Get a short-lived link to view a photo | 1 |
| 28 | DELETE | `/attachments/:attachmentId` | Remove an upload not yet used | 1 |
| 29 | POST | `/attachments/:attachmentId/scan` | Read the receipt with OCR | 3 |

### Expenses

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 30 | POST | `/trips/:tripId/expenses` | Add an expense | 1 |
| 31 | GET | `/trips/:tripId/expenses` | Timeline, with search and filters | 1 |
| 32 | GET | `/expenses/:expenseId` | Full expense record | 1 |
| 33 | PATCH | `/expenses/:expenseId` | Edit an expense | 1 |
| 34 | DELETE | `/expenses/:expenseId` | Soft delete, with a reason | 1 |
| 35 | POST | `/trips/:tripId/expenses/check-duplicates` | Look for similar expenses | 2 |
| 36 | POST | `/expenses/:expenseId/confirm` | Payer confirms | 2 |
| 37 | POST | `/expenses/:expenseId/dispute` | Raise a dispute | 2 |
| 38 | POST | `/expenses/:expenseId/comments` | Add a comment | 2 |
| 39 | GET | `/expenses/:expenseId/history` | Change history | 2 |

### Balances and settlements

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 40 | GET | `/trips/:tripId/balances` | Paid, share and net for each member | 1 |
| 41 | GET | `/trips/:tripId/settlements/plan` | Suggested repayments | 1 |
| 42 | POST | `/trips/:tripId/settlements` | Record a repayment | 1 |
| 43 | GET | `/trips/:tripId/settlements` | Repayments recorded | 1 |
| 44 | DELETE | `/settlements/:settlementId` | Cancel a repayment recorded by mistake | 1 |

### Reports and map

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 45 | GET | `/trips/:tripId/reports/summary` | Totals by category and person | 1 |
| 46 | GET | `/trips/:tripId/reports/export` | Download as PDF or Excel | 2 |
| 47 | GET | `/trips/:tripId/map` | Expenses grouped by place | 3 |

### Notifications

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 48 | GET | `/notifications` | My notifications and unread count | 1 |
| 49 | PATCH | `/notifications/:notificationId/read` | Mark one as read | 1 |
| 50 | PATCH | `/notifications/read-all` | Mark all as read | 1 |
| 51 | POST | `/devices` | Register a phone for push notifications | 2 |
| 52 | DELETE | `/devices/:deviceId` | Stop push notifications on a phone | 2 |

### Location

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 54 | GET | `/geocode/reverse` | Turn GPS coordinates into an address | 1 |

### Notification settings

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 57 | PATCH | `/trips/:tripId/notifications` | Mute or unmute a trip, for me | 1 |
| 58 | GET | `/notifications/unread-count` | My unread total, across every trip | 1 |

### System

| # | Method | Endpoint | Purpose | Phase |
|---|---|---|---|---|
| 53 | GET | `/health` | Check the API and database (**Public**) | 1 |

---

## 3. Endpoint details

Responses below show the contents of `data`. Endpoints not listed here need nothing beyond the table above.

### 3.1 Auth and users

#### POST `/auth/register` → 201

Send `email`, `phone` or both. The password needs at least 8 characters.

```json
{ "name": "Kshitiz", "email": "kshitiz@example.com", "phone": "+910000000000", "password": "********" }
```

```json
{
  "user": { "id": "665f...01", "name": "Kshitiz", "email": "kshitiz@example.com" },
  "accessToken": "eyJ...",
  "refreshToken": "eyJ..."
}
```

#### POST `/auth/login` → 200

`identifier` is an email or a phone number. The response is the same as register. A wrong identifier and a wrong password give the same 401 message, so nobody can test which accounts exist.

```json
{ "identifier": "kshitiz@example.com", "password": "********" }
```

#### POST `/auth/otp/request` → 200

Signing in with a one-time code is an alternative to the password, not a
replacement: both work on the same account, and both end in the same token pair.

Body: `{ "identifier": "kshitiz@example.com" }`. `identifier` is an email or a
phone number, exactly as login accepts them. The code is always emailed to the
address on the account.

```json
{ "sent": true }
```

The answer is **always** this, so nobody can learn which addresses have an
account. Nothing is actually sent when the identifier matches no account, when
the account has no email address, or when a code was already sent in the last
minute.

#### POST `/auth/otp/verify` → 200

Body: `{ "identifier": "kshitiz@example.com", "code": "042137" }`. The response is
the same as login: `user`, `accessToken` and `refreshToken`.

| Rule | Behaviour |
|---|---|
| Length | Exactly 6 digits. Leading zeros count. |
| Lifetime | 10 minutes |
| Uses | One. A second attempt with the same code gives 401. |
| Wrong guesses | 5, then the code is thrown away and a new one must be asked for |
| Newer code | Asking for a code destroys the previous one |
| Storage | Only an argon2 hash of the code is kept, never the digits |

A wrong code, an expired code and an unknown account all answer `401
UNAUTHENTICATED` with the same body as a wrong password.

#### POST `/auth/refresh` → 200

Body: `{ "refreshToken": "..." }`. Returns a new pair, and the old refresh token stops working. Access tokens last 15 minutes and refresh tokens 30 days.

#### POST `/auth/logout` → 204

Body: `{ "refreshToken": "..." }`

#### POST `/auth/forgot-password` → 200, POST `/auth/reset-password` → 200

Bodies: `{ "identifier": "..." }` and `{ "token": "...", "newPassword": "..." }`. Forgot-password always returns 200, even when no account matches.

#### PATCH `/users/me` → 200

All fields are optional.

```json
{
  "name": "Kshitiz",
  "preferences": { "pushEnabled": true, "askLocation": true, "currency": "INR" }
}
```

#### PATCH `/users/me/password` → 204

Body: `{ "currentPassword": "...", "newPassword": "..." }`. Logs out all other sessions.

#### GET `/users/me/contacts` → 200

Use `?excludeTripId=` to leave out people already in a trip. Returns `[{ "id", "name" }]`.

### 3.2 Trips

#### POST `/trips` → 201

The creator becomes admin. `endDate` cannot be before `startDate`.

```json
{
  "name": "Manali Trip 2026",
  "destination": "Manali, Himachal Pradesh",
  "startDate": "2026-12-26",
  "endDate": "2026-12-29",
  "currency": "INR",
  "requirePayerConfirmation": true
}
```

#### GET `/trips` → 200

Filter with `?status=active|past|archived`. A trip becomes `past` once its end date has passed; this is worked out when read, not stored.

```json
[
  {
    "id": "6660...10",
    "name": "Manali Trip 2026",
    "destination": "Manali, Himachal Pradesh",
    "startDate": "2026-12-26",
    "endDate": "2026-12-29",
    "status": "active",
    "memberCount": 5,
    "expenseCount": 5,
    "totalSpent": 980000,
    "cover": {
      "id": "6662...09",
      "url": "https://...",
      "expiresAt": "2026-12-27T04:45:00.000Z"
    }
  }
]
```

#### GET `/trips/:tripId` → 200

The fields above, plus `currency`, `requirePayerConfirmation`, `myRole`, `myNet`, `muted`, `members` and the three `latestExpenses`. `muted` is the reader's own notification setting for this trip; see endpoint 57.

#### The trip cover

A trip may have one cover photo. Every trip response carries `cover`, which is
`null` when there is none:

```json
{ "id": "6662...09", "url": "https://...", "expiresAt": "2026-12-27T04:45:00.000Z" }
```

`url` is a signed link built exactly like endpoint 27's and valid for the same
ten minutes. It appears on endpoints 12, 13, 14, 15, 25 and **24**, so anyone
holding an invite link can see the cover before joining. A cover should not be a
private picture.

The app sets one after the trip exists: upload with endpoint 26, then send the
id to endpoint 15. Trips created before covers existed simply report `null`.

#### PATCH `/trips/:tripId` → 200

Accepts any field from create, except `currency` once the trip has expenses, plus
`coverAttachmentId`.

```json
{ "name": "Manali Trip 2026", "coverAttachmentId": "6662...09" }
```

| `coverAttachmentId` | Effect |
|---|---|
| Left out | The cover does not change |
| An attachment id | That photo becomes the cover |
| `null` | The trip has no cover |

- Only an admin may set or remove it, like every other field here.
- The photo must belong to this trip, have been uploaded by the person asking,
  and not be attached to an expense. Anything else is `400 VALIDATION_ERROR` with
  `fields.coverAttachmentId`, and nothing about the trip changes.
- Sending the id that is already the cover succeeds, whoever uploaded it.
- A cover counts as in use: it cannot become an expense's proof, and endpoint 28
  answers 409 for it. Replacing or removing one makes it an ordinary unused
  upload, which the clean-up in §3.4 deletes seven days later.

#### DELETE `/trips/:tripId` → 204

Archives the trip. No expense or photo is deleted.

### 3.3 Members and invites

#### POST `/trips/:tripId/members` → 201

Body: `{ "userId": "665f...02" }`. Works only for someone who has already shared a trip with the admin. Everyone else joins by invite.

#### PATCH `/trips/:tripId/members/:userId` → 200

Body: `{ "role": "admin" }`. A trip must always keep at least one admin.

#### DELETE `/trips/:tripId/members/:userId` → 204

Admins can remove anyone. Members can remove only themselves. Membership becomes `left`; past expenses, shares and any unpaid balance stay in the trip.

#### POST `/trips/:tripId/invites` → 201

Body is optional: `{ "expiresInDays": 7, "maxUses": 20 }`. The app draws the QR code from `url`.

```json
{ "id": "6661...01", "code": "k7Pq2xVb9T", "url": "https://<APP_DOMAIN>/join/k7Pq2xVb9T", "expiresAt": "2027-01-02T10:00:00.000Z" }
```

#### GET `/invites/:code` → 200

Shows only `tripName`, `destination`, dates, `invitedBy`, `memberCount` and `cover`. No expenses or contact details.

#### POST `/invites/:code/accept` → 200

Returns the trip. Gives 409 if already a member, or 410 if the invite has expired. A former member becomes active again.

### 3.4 Attachments

A photo is required, so the app **uploads the photo first** and then sends its id with the expense.

#### POST `/trips/:tripId/attachments` → 201

`multipart/form-data`:

| Field | Required | Notes |
|---|---|---|
| `file` | Yes | Image, 10 MB maximum |
| `source` | Yes | `camera` or `gallery` |
| `capturedAt` | No | Time from the photo's metadata. For context only, not trusted. |

```json
{ "id": "6662...01", "source": "camera", "mimeType": "image/jpeg", "size": 482113, "uploadedAt": "2026-12-26T15:11:40.000Z" }
```

Uploads that nothing is using are deleted automatically after 7 days. "Using"
means an expense's proof or a trip's cover, and the 7 days are counted from when
the photo was last touched, so a cover that has just been replaced gets a full
week before it goes.

#### GET `/attachments/:attachmentId/url` → 200

`{ "url": "https://...", "expiresAt": "..." }`. The link works for 10 minutes. Photos are never public.

#### POST `/attachments/:attachmentId/scan` → 200

Returns `{ "merchant", "date", "total", "tax" }` to pre-fill the form. The user must check the values before saving.

### 3.5 Expenses

#### POST `/trips/:tripId/expenses` → 201

```json
{
  "clientId": "0b0e6c1e-6a0f-4a55-9d0e-0f4b3a1c7f11",
  "description": "Dinner",
  "amount": 50000,
  "currency": "INR",
  "category": "food",
  "paymentMethod": "upi",
  "paidBy": "665f...02",
  "attachmentIds": ["6662...01"],
  "recordedAt": "2026-12-26T15:12:00.000Z",
  "location": {
    "source": "gps",
    "latitude": 32.253,
    "longitude": 77.178,
    "accuracyM": 12,
    "address": "Old Manali"
  },
  "split": {
    "method": "equal",
    "participants": [
      { "userId": "665f...01" },
      { "userId": "665f...02" },
      { "userId": "665f...03" },
      { "userId": "665f...04" },
      { "userId": "665f...05" }
    ]
  }
}
```

**Split input**

| Method | Each participant sends | Rule |
|---|---|---|
| `equal` | `userId` | Leave a person out to exclude them. Spare paise go to the first people in the list. |
| `amount` | `userId`, `amount` | Amounts must add up to the total |
| `percent` | `userId`, `percent` | Up to 2 decimals and must add up to 100. The last person takes the rounding difference. |

**Server rules**

1. `description`, `amount` above 0, `category`, `paymentMethod`, `paidBy`, `split` and at least one attachment are required.
2. The payer and every participant must be active members of the trip.
3. Attachments must belong to this trip, be uploaded by this user and not be in use.
4. `currency` must match the trip currency until Phase 3.
5. `addedBy` comes from the token, and `serverCreatedAt` from the server clock.
6. The first status is `confirmed` if the payer is also the recorder. Otherwise it is `pending`, or `recorded` if the trip does not ask for confirmation.
7. `clientId` is a UUID made on the phone. Sending the same one again returns the existing expense with **200** and does not create a second one. This makes offline sync safe to retry.
8. The expense, its history entry and its notification are saved in one MongoDB transaction.

**Location**

| `source` | Send | Notes |
|---|---|---|
| `gps` | `latitude`, `longitude`, `accuracyM`, and `address` if known | From the phone's GPS, which is free. `address` is optional. |
| `manual` | `address` | The user typed the place |
| `none` | Nothing else | Permission refused or location turned off |

A missing address never blocks an expense. See [3.9 Location](#39-location) for how to get one.

#### Expense object

Returned by create, get and edit.

```json
{
  "id": "6663...05",
  "tripId": "6660...10",
  "clientId": "0b0e6c1e-6a0f-4a55-9d0e-0f4b3a1c7f11",
  "description": "Dinner",
  "amount": 50000,
  "currency": "INR",
  "category": "food",
  "paymentMethod": "upi",
  "paidBy": { "id": "665f...02", "name": "Sagar" },
  "addedBy": { "id": "665f...01", "name": "Kshitiz" },
  "status": "pending",
  "isEdited": false,
  "version": 1,
  "attachments": [{ "id": "6662...01", "source": "camera" }],
  "location": { "source": "gps", "latitude": 32.253, "longitude": 77.178, "accuracyM": 12, "address": "Old Manali" },
  "split": {
    "method": "equal",
    "participants": [{ "userId": "665f...01", "name": "Kshitiz", "share": 10000 }]
  },
  "recordedAt": "2026-12-26T15:12:00.000Z",
  "serverCreatedAt": "2026-12-26T15:12:02.114Z",
  "deletedAt": null
}
```

(One participant shown to keep the example short.)

#### GET `/trips/:tripId/expenses` → 200

Newest first, with paging.

| Query | Example | Notes |
|---|---|---|
| `search` | `dinner` | Description and address |
| `paidBy`, `addedBy` | `665f...02` | User id |
| `category` | `food` | |
| `paymentMethod` | `upi` | |
| `status` | `pending` | |
| `edited` | `true` | |
| `deleted` | `include` or `only` | Deleted expenses are hidden by default |
| `from`, `to` | `2026-12-26` | Based on `recordedAt` |

#### PATCH `/expenses/:expenseId` → 200

Send only what changes, plus the `version` you last read. Send `reason` if `amount` or `paidBy` changes.

```json
{ "version": 1, "amount": 55000, "reason": "Forgot to include the dessert" }
```

- An old `version` gives 409, so two people cannot overwrite each other.
- `addedBy`, `clientId` and `serverCreatedAt` can never change.
- If `amount` changes without a new `split`, equal splits are recalculated and other splits are scaled in proportion.
- Changing `amount` or `paidBy` works out the status again, using the same rule as create but comparing the payer with **the person editing**.
- To change photos, send the full new `attachmentIds` list. It cannot be empty, and replaced photos stay in the history.

#### DELETE `/expenses/:expenseId` → 204

Body: `{ "reason": "Entered twice" }`. This is a soft delete: the expense leaves totals and balances, but its record and history remain.

#### POST `/trips/:tripId/expenses/check-duplicates` → 200

The app calls this before saving. It is only a warning and never blocks the expense.

```json
{ "amount": 50000, "category": "food", "recordedAt": "2026-12-26T15:12:00.000Z", "latitude": 32.253, "longitude": 77.178 }
```

Returns matching expenses, or an empty list. A match has the same amount and category within 24 hours; closeness of location ranks the results.

#### POST `/expenses/:expenseId/confirm` → 200

Optional body: `{ "comment": "Yes, I paid" }`. Allowed from `pending` or `disputed`. The status becomes `confirmed`.

#### POST `/expenses/:expenseId/dispute` → 200

`reason` is `wrong_amount`, `not_payer`, `duplicate` or `other`. A comment is required for `other`. A disputed expense still counts in balances until it is edited or deleted.

```json
{ "reason": "wrong_amount", "comment": "The bill was 450" }
```

#### POST `/expenses/:expenseId/comments` → 201

Body: `{ "text": "Bill photo is blurred" }`

#### GET `/expenses/:expenseId/history` → 200

Newest first. History can never be edited or deleted. Actions: `created`, `edited`, `confirmed`, `disputed`, `commented`, `deleted`.

```json
[
  {
    "id": "6664...02",
    "action": "edited",
    "actor": { "id": "665f...01", "name": "Kshitiz" },
    "changes": [{ "field": "amount", "from": 50000, "to": 55000 }],
    "reason": "Forgot to include the dessert",
    "createdAt": "2026-12-27T04:35:00.000Z"
  }
]
```

### 3.6 Balances and settlements

#### GET `/trips/:tripId/balances` → 200

`net = paid - share + repayments sent - repayments received`

A positive `net` means the person gets money back. All `net` values in a trip always add up to 0.

```json
{
  "currency": "INR",
  "totalSpent": 980000,
  "disputedCount": 0,
  "members": [
    { "userId": "665f...01", "name": "Kshitiz", "paid": 500000, "share": 196000, "net": 304000 },
    { "userId": "665f...02", "name": "Sagar", "paid": 110000, "share": 196000, "net": -86000 },
    { "userId": "665f...03", "name": "Rahul", "paid": 120000, "share": 196000, "net": -76000 },
    { "userId": "665f...04", "name": "Aman", "paid": 250000, "share": 196000, "net": 54000 },
    { "userId": "665f...05", "name": "Mohit", "paid": 0, "share": 196000, "net": -196000 }
  ]
}
```

#### GET `/trips/:tripId/settlements/plan` → 200

Matches the largest debt with the largest credit until everyone reaches 0. This needs at most (members - 1) repayments.

```json
[
  { "from": { "id": "665f...05", "name": "Mohit" }, "to": { "id": "665f...01", "name": "Kshitiz" }, "amount": 196000 },
  { "from": { "id": "665f...02", "name": "Sagar" }, "to": { "id": "665f...01", "name": "Kshitiz" }, "amount": 86000 },
  { "from": { "id": "665f...03", "name": "Rahul" }, "to": { "id": "665f...01", "name": "Kshitiz" }, "amount": 22000 },
  { "from": { "id": "665f...03", "name": "Rahul" }, "to": { "id": "665f...04", "name": "Aman" }, "amount": 54000 }
]
```

#### POST `/trips/:tripId/settlements` → 201

Records a repayment made outside the app. The API does not move money.

```json
{ "clientId": "8a5d3c0e-2b1f-4c77-8a11-5d2e9b7c6f20", "from": "665f...05", "to": "665f...01", "amount": 196000, "paymentMethod": "upi", "reference": "optional note" }
```

`from` and `to` must be different trip members. `clientId` prevents double entry, as with expenses.

#### DELETE `/settlements/:settlementId` → 204

Body: `{ "reason": "..." }`. Marks it `cancelled`, and balances go back to what they were. Allowed for whoever recorded it, or an admin.

### 3.7 Reports and map

#### GET `/trips/:tripId/reports/summary` → 200

```json
{
  "totalSpent": 980000,
  "byCategory": [{ "category": "stay", "amount": 500000, "count": 1 }],
  "byPerson": [{ "userId": "665f...01", "name": "Kshitiz", "paid": 500000, "share": 196000 }]
}
```

#### GET `/trips/:tripId/reports/export?format=pdf` → 200

`format` is `pdf` or `xlsx`. The response is the file itself, not JSON.

#### GET `/trips/:tripId/map` → 200

```json
{
  "places": [{ "address": "Old Manali", "latitude": 32.253, "longitude": 77.178, "total": 50000, "expenseIds": ["6663...05"] }],
  "withoutGpsCount": 0
}
```

### 3.8 Notifications

#### GET `/notifications` → 200

Newest first, with paging. Filter with `?unread=true`. The unread total across
every trip is in `meta.unreadCount`.

```json
{
  "success": true,
  "data": [
    {
      "id": "6665...01",
      "type": "expense_added",
      "message": "Rahul recorded Hotel booking (INR 5000.00) as paid by you. Is this right?",
      "tripId": "6660...10",
      "tripName": "Manali Trip 2026",
      "actor": { "id": "665f...03", "name": "Rahul" },
      "expenseId": "6663...01",
      "settlementId": null,
      "data": {
        "description": "Hotel booking",
        "amount": 500000,
        "currency": "INR",
        "share": 100000,
        "isPayer": true,
        "needsConfirmation": true,
        "reason": null,
        "role": null
      },
      "readAt": null,
      "createdAt": "2026-12-26T04:01:00.000Z"
    }
  ],
  "meta": { "page": 1, "limit": 20, "total": 37, "unreadCount": 4 }
}
```

Every notification carries the type, the trip's id **and name**, who did it, and
the id of the expense or repayment it concerns, so the app can render the line
and open the right screen without another request. `message` is a ready-made
sentence; the app may build its own from the fields instead. All money is
integer paise.

`data` fields, all present and `null` or `false` when they do not apply:

| Field | Meaning |
|---|---|
| `description`, `amount`, `currency` | The expense, or the repayment's amount |
| `share` | The **reader's own** share, or `null` when they are not in the split |
| `isPayer` | The reader is the payer of this expense |
| `needsConfirmation` | The reader is being asked to confirm it |
| `reason` | The dispute reason, or why something was deleted or cancelled |
| `role` | The role the reader was given |

#### Who is notified

| # | Event | Type | Sent to |
|---|---|---|---|
| 1 | An expense is added | `expense_added` | **Every member of the trip** |
| 2 | Its amount, payer or split changes | `expense_edited` | Everyone in the old split or the new one, and the old and new payer |
| 3 | The payer confirms it | `expense_confirmed` | The person who added it |
| 4 | It is disputed | `expense_disputed` | The person who added it, and the payer |
| 5 | Somebody comments on it | `expense_commented` | The person who added it, the payer, and everyone who commented earlier |
| 6 | It is deleted | `expense_deleted` | Everyone in its split, and the payer |
| 7 | A repayment is recorded | `settlement_recorded` | The other person in it, or both when somebody else recorded it |
| 8 | A repayment is cancelled | `settlement_cancelled` | The same people as 7 |
| 9 | Somebody is added straight to a trip | `member_added` | That person |
| 10 | Somebody joins by invite | `member_joined` | The trip's admins |
| 11 | Somebody leaves | `member_left` | The remaining admins |
| 12 | Somebody is made an admin | `member_promoted` | That person |
| 13 | Somebody is removed | `member_removed` | That person |
| 14 | The trip is archived | `trip_archived` | Every member |

Rules that hold for all of them:

- **Nobody is notified about their own action**, even when they are in the
  split, the payer, or a party to the repayment.
- **One person gets at most one notification per event**, however many rules
  match. On a new expense the payer gets a single `expense_added` that also says
  it is recorded as paid by them, and whether they must confirm it — never two.
- **Saved in the same transaction as the change**, so one cannot exist without
  the other, and a retried request — the same `clientId` on an expense or a
  repayment — does not create a second one.
- **Only current members are notified.** The one exception is event 13: the
  person just removed is told, and that notification gives them no access to the
  trip, which still answers 404 for them.
- **Only the owner can read or mark one.** Another person's id answers 404.

Nothing is sent for an edit that only touches the description, category, photos
or place, and nothing is sent when the change itself was refused.

#### Muting a trip

#### PATCH `/trips/:tripId/notifications` → 200

Body: `{ "muted": true }`. Any member may mute a trip **for themselves**; it
changes nothing for anyone else. `GET /trips/:tripId` reports the reader's own
setting as `muted`.

```json
{ "muted": true }
```

While a trip is muted no notifications are written for that member, apart from
three the mute cannot silence:

- being removed from the trip (13),
- a dispute on an expense they added or paid for (4), and
- an expense waiting for their confirmation (1 and 2).

#### GET `/notifications/unread-count` → 200

One number, across every trip, without loading the list — for the badge on the
app icon.

```json
{ "unreadCount": 4 }
```

#### PATCH `/notifications/:notificationId/read` → 200

Returns the notification with `readAt` set, and the new unread total. Repeating
it is harmless.

```json
{ "notification": { "id": "6665...01", "readAt": "2026-12-27T05:00:00.000Z" }, "unreadCount": 3 }
```

#### PATCH `/notifications/read-all` → 200

```json
{ "read": 7, "unreadCount": 0 }
```

`read` counts the ones this call changed.

#### POST `/devices` → 201

Body: `{ "token": "<FCM_TOKEN>", "platform": "android" }`

### 3.9 Location

1. React Native asks for location permission when the user adds an expense.
2. The phone's GPS gives latitude, longitude and accuracy.
3. The app calls the endpoint below to get an address. This step is optional.
4. The app sends the coordinates, and the address if there is one, with the expense (endpoint 30).

Steps 1, 2 and 4 need no paid location service.

#### GET `/geocode/reverse?latitude=32.2396&longitude=77.1887` → 200

```json
{ "address": "Old Manali, Himachal Pradesh", "attribution": "© OpenStreetMap contributors" }
```

- **Provider:** Nominatim, the free OpenStreetMap geocoder. The app calls our API, never Nominatim directly, so the provider can be changed without an app update.
- **Limits:** the public Nominatim server allows at most 1 request per second for the whole app. Queue requests and send a User-Agent that identifies the app. If usage grows, host Nominatim ourselves or use a paid provider.
- **Cache:** save results in `geocodeCache`, with coordinates rounded to 4 decimals (about 11 m), so nearby expenses do not trigger a new request.
- **Failure:** if the provider is slow (over 3 seconds) or down, return 200 with `"address": null`. The app then saves the coordinates alone.
- **Credit:** show the attribution text in the app wherever these addresses appear.

---

## 4. MongoDB collections

| Collection | Main fields | Indexes |
|---|---|---|
| `users` | name, email, phone, passwordHash, preferences | `email` and `phone`: unique when present |
| `sessions` | userId, familyId, refreshTokenHash, usedAt, expiresAt | `refreshTokenHash` unique; `familyId`; `expiresAt` TTL |
| `loginCodes` | userId, codeHash, attempts, consumedAt, expiresAt | `userId + createdAt`; `expiresAt` TTL |
| `trips` | name, destination, startDate, endDate, currency, ownerId, requirePayerConfirmation, coverAttachmentId, archivedAt | `ownerId` |
| `tripMembers` | tripId, userId, role, status (`active`, `left`), joinedAt, muted | `tripId + userId` unique; `userId + status` |
| `invites` | tripId, code, createdBy, expiresAt, maxUses, uses, revokedAt | `code` unique; `tripId` |
| `attachments` | tripId, expenseId, coverTripId, uploadedBy, storageKey, mimeType, size, source, capturedAt | `expenseId`; `tripId`; `coverTripId`; `expenseId + coverTripId + updatedAt` |
| `expenses` | All fields of the expense object. Participants and their shares are embedded. | `tripId + recordedAt`; `addedBy + clientId` unique; `tripId + paidBy`; `tripId + amount + category` |
| `expenseHistory` | expenseId, actorId, action, changes, reason, createdAt | `expenseId + createdAt` |
| `settlements` | tripId, from, to, amount, paymentMethod, reference, recordedBy, clientId, status (`recorded`, `cancelled`) | `tripId`; `recordedBy + clientId` unique |
| `notifications` | userId, type, tripId, tripName, actorId, actorName, expenseId, settlementId, message, data, readAt, createdAt | `userId + createdAt`; `userId + readAt` |
| `devices` | userId, token, platform | `token` unique |
| `geocodeCache` | key (rounded coordinates), address, createdAt | `key` unique |

- **Transactions need a replica set.** MongoDB Atlas has this already. A local MongoDB must be started as a single-node replica set.
- **Photos do not go in MongoDB.** Store the file in S3-compatible storage and keep only its `storageKey`.
- **A photo is used once.** `expenseId` and `coverTripId` are never both set. `trips.coverAttachmentId` points back, so one query fetches the covers for a whole list of trips.
- **Shares are saved with each expense**, so later membership changes never alter old splits.
- **Balances are calculated, not stored**, so they cannot drift from the expenses.

---

## 5. Which screen uses which endpoint

| Screen | Endpoints (by number) |
|---|---|
| Log in / create account | 1, 2, 3 |
| Home / My trips | 11, 13, 48 |
| Create trip | 12 |
| Invite friends | 10, 18, 21 |
| Joining from a link or QR code | 24, 25 |
| Trip dashboard | 14 |
| Members and trip rules | 15, 17, 19, 20 |
| Add expense, split, location | 17, 26, 30, 54 |
| Duplicate warning | 35 |
| Timeline and filters | 31 |
| Expense detail | 27, 32, 38, 39 |
| Payer confirmation, dispute | 36, 37 |
| Edit or delete expense | 33, 34 |
| Balances | 40 |
| Settle up | 41, 42, 43, 44 |
| Reports | 45, 46 |
| Map | 47 |
| Notifications | 48, 49, 50 |
| Profile and settings | 4, 7, 8, 9 |

---

## 6. Build order

Each step can be tested before starting the next.

1. **Setup:** Express app, MongoDB connection, error handler, request validation, `/health`
2. **Auth and users:** 1 to 4, 7 to 9
3. **Trips, members and invites:** 10, 12 to 25
4. **Photos:** 26 to 28
5. **Expenses:** 30 to 34, 11, 54. Write history entries from the first day, even though the history endpoint is Phase 2.
6. **Balances and settlements:** 40 to 45, with unit tests for splitting and rounding
7. **Phase 2:** 5, 6, 35 to 39, 46, 48 to 52
8. **Phase 3:** 29, 47, multiple currencies

Until step 7 adds confirming, create trips with `requirePayerConfirmation: false`. Otherwise expenses stay `pending` with no way to confirm them.

---

## 7. Decisions to confirm

The API above assumes the first option in each row.

| Decision | Assumed here | Alternative |
|---|---|---|
| Login | Email or phone with a password, **or** a one-time code emailed to the account (endpoints 55 and 56). The wireframe needs a password field added. | One-time code by SMS, which needs a paid SMS provider |
| Photo source | Camera and gallery, with the source shown | Camera only |
| Payer confirmation | Each trip chooses | Always on |
| Address lookup | Nominatim (OpenStreetMap), free | Google Maps or Mapbox, paid beyond their free usage |
| Photo storage | S3-compatible storage | Cloudinary, or a local folder during development |

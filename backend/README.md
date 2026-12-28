# Trip Expense & Proof Tracker — backend (Phase 1 MVP)

REST API for the Trip Expense & Proof Tracker. Node.js 24, Express 5, MongoDB
with Mongoose, JavaScript ES modules.

> Every expense has a person, a place, a time and proof.

[`../API.md`](../API.md) is the contract for behaviour. [`../PLAN.md`](../PLAN.md)
is the contract for structure and build order. Where this code and `API.md`
disagree, `API.md` wins.

## What is in Phase 1

24 endpoints, numbered as in `API.md`:

| Group                  | Endpoints                                          |
| ---------------------- | -------------------------------------------------- |
| System                 | 53                                                 |
| Auth                   | 1, 2, 3, 4, **55**, **56**                         |
| Users                  | 7, 8, 9, 10, 11                                    |
| Trips                  | 12, 13, 14, 15, 16                                 |
| Members & invites      | 17–25                                              |
| Attachments            | 26, 27, 28                                         |
| Expenses               | 30, 31, 32, 33, 34, **36**, **37**, **38**, **39** |
| Balances & settlements | 40, 41, 42, 43, 44                                 |
| Reports                | 45                                                 |
| Notifications          | **48**, **49**, **50**, **57**, **58**             |
| Location               | 54                                                 |

Endpoints **36** (confirm), **37** (dispute), **38** (comments) and **39**
(history) are Phase 2 in `API.md`, built early so a trip can turn on "ask payers
to confirm" without expenses sitting at `pending` for ever, and so the app can
show who changed an expense and why. They behave exactly as `API.md` §3.5
describes, with one addition it asks for: each history entry also carries
`comment`, the text someone typed, next to the machine-readable `reason`.

A comment changes nothing on the expense itself — no `version` bump, no
`isEdited` — it only appends to the record.

One extra route exists to make endpoint 27 work:
`GET /attachments/:attachmentId/file`. It takes no bearer token, because the
signature in the link _is_ the credential. Photos are never public and never
served from a static directory.

Every other Phase 2 and 3 endpoint is not built and is not stubbed.
`expenseHistory` entries are written from day one anyway, in the same
transaction as the change they record, because the history endpoint (39) will
read them later.

## Setup

**First time? Follow [the main README](../README.md#run-everything)**, which goes
from an empty laptop to a running app.

Requires Node.js 24 or newer and a MongoDB **replica set** — transactions do not
work without one. With the database running:

```bash
npm ci
cp .env.example .env     # then fill in JWT_ACCESS_SECRET and SIGNED_URL_SECRET
npm run seed             # sample people and a sample trip
npm run dev
```

With the values in `.env.example`, the API listens on `http://127.0.0.1:5055`,
with everything under `/api/v1`. Check it at
<http://127.0.0.1:5055/api/v1/health>.

### Database without Docker

**Installed on this computer.** You need `mongod` and `mongosh`. On a Mac:

```bash
brew tap mongodb/brew
brew install mongodb-community mongosh
```

Start it, and leave this terminal open:

```bash
mkdir -p ~/tripledger-db
mongod --dbpath ~/tripledger-db --replSet rs0 --bind_ip 127.0.0.1 --port 27018
```

The first time only, in another terminal:

```bash
mongosh --port 27018 --eval "rs.initiate({_id:'rs0',members:[{_id:0,host:'127.0.0.1:27018'}]})"
```

**Online.** MongoDB Atlas is already a replica set. Put its connection string in
`MONGODB_URI`.

### Configuration errors

A missing or malformed setting stops the process before it listens, naming the
key that is wrong.

## Environment

Every setting lives in `.env.example`. The ones without a default must be set.

| Key                          | Required                         | Notes                                                    |
| ---------------------------- | -------------------------------- | -------------------------------------------------------- |
| `NODE_ENV`                   | no                               | `development`, `test` or `production`                    |
| `HOST`, `PORT`               | no                               | default `0.0.0.0:5000`                                   |
| `MONGODB_URI`                | **yes**                          | must point at a replica set                              |
| `MONGODB_DB_NAME`            | no                               | database inside the cluster                              |
| `JWT_ACCESS_SECRET`          | **yes**                          | at least 32 characters                                   |
| `ACCESS_TOKEN_TTL`           | no                               | default `15m`                                            |
| `REFRESH_TOKEN_TTL_DAYS`     | no                               | default `30`                                             |
| `SIGNED_URL_SECRET`          | **yes**                          | at least 32 characters, signs photo links                |
| `SIGNED_URL_TTL_MINUTES`     | no                               | default `10`                                             |
| `API_BASE_URL`               | **yes**                          | photo links are built from it                            |
| `APP_DOMAIN`                 | **yes**                          | invite links point at `https://<APP_DOMAIN>/join/<code>` |
| `CORS_ORIGINS`               | no                               | comma separated; empty refuses all browser origins       |
| `TRUST_PROXY`                | no                               | must match the hosting or per-IP limits count the proxy  |
| `LOG_LEVEL`                  | no                               | default `info`                                           |
| `RATE_LIMIT_ENABLED`         | no                               | default `true`                                           |
| `STORAGE_DRIVER`             | no                               | `local` in Phase 1                                       |
| `STORAGE_LOCAL_DIR`          | no                               | default `./uploads`                                      |
| `NOMINATIM_BASE_URL`         | no                               | OpenStreetMap by default                                 |
| `NOMINATIM_USER_AGENT`       | **yes**                          | the public service requires an identifying agent         |
| `GEOCODE_TIMEOUT_MS`         | no                               | default `3000`; a slow provider returns `address: null`  |
| `EMAIL_DRIVER`               | no                               | `file` (default) or `smtp`                               |
| `EMAIL_FROM`                 | no                               | the From header on every message                         |
| `EMAIL_OUTBOX_DIR`           | no                               | where the `file` driver writes, default `./tmp/outbox`   |
| `SMTP_HOST`                  | only for `smtp`                  |                                                          |
| `SMTP_PORT`                  | no                               | default `587`                                            |
| `SMTP_SECURE`                | no                               | `true` for port 465, `false` for 587 with STARTTLS       |
| `SMTP_USER`, `SMTP_PASSWORD` | only if the server needs a login |                                                          |
| `SEED_PASSWORD`              | no                               | password given to the seeded accounts                    |

Use different secrets and a different database for development, test and
production. Never commit a filled-in `.env`; `.gitignore` already excludes it,
along with `uploads/` and `node_modules/`.

## Running it

```bash
npm run dev           # watch mode
npm start             # once
npm run lint          # ESLint, must exit 0
npm test              # Vitest, against an in-memory replica set
npm run seed          # load the reference Manali trip, idempotently
npm run cleanup:uploads   # delete uploads never attached to an expense
```

Tests need no network and no Atlas cluster: `mongodb-memory-server` starts its
own replica set, which `tests/globalSetup.js` configures once per run. Point
`TEST_MONGODB_URI` at a running replica set to use that instead.

`npm run cleanup:uploads` is the Phase 1 stand-in for a scheduled job. Run it
daily from cron; PLAN.md Step 9 moves it into BullMQ.

## Signing in

Two ways, both ending in the same token pair:

```bash
# With a password
curl -X POST localhost:5055/api/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"identifier":"kshitiz@example.com","password":"..."}'

# With a code emailed to the account
curl -X POST localhost:5055/api/v1/auth/otp/request \
  -H 'Content-Type: application/json' -d '{"identifier":"kshitiz@example.com"}'
curl -X POST localhost:5055/api/v1/auth/otp/verify \
  -H 'Content-Type: application/json' \
  -d '{"identifier":"kshitiz@example.com","code":"042137"}'
```

With `EMAIL_DRIVER=file` nothing is sent: the message is written to
`EMAIL_OUTBOX_DIR` as a `.eml` file you can open in any mail client, so the whole
flow works with no mail account. Point `EMAIL_DRIVER=smtp` at a real server to
send for real.

Codes are six digits, last ten minutes, work once, and are thrown away after
five wrong guesses. Only an argon2 hash is stored. `/auth/otp/request` always
answers `{ "sent": true }`, whatever the address, so it cannot be used to find
out who has an account.

## The seed

`npm run seed` loads **Manali Trip 2026** — five members, five expenses, each
with one photo, every expense split equally. It goes through the same services
the API does, so the seeded data obeys every rule a real request would. Running
it twice leaves one trip: users match on email, the trip on owner and name, and
each expense on a fixed `clientId`, which is the same retry protection endpoint
30 relies on.

It prints the balances and the settlement plan when it finishes.

```
GET /trips/:tripId/balances     totalSpent 980000, nets +304000 / -86000 / -76000 / +54000 / -196000
GET /trips/:tripId/settlements/plan
  Mohit → Kshitiz  196000
  Sagar → Kshitiz   86000
  Rahul → Kshitiz   22000
  Rahul → Aman      54000
```

Sign in as `kshitiz@example.com` (or any of the five) with `SEED_PASSWORD`.

## Docker

```bash
docker build -t trip-expense-backend .
docker run --rm -p 5055:5055 -e HOST=0.0.0.0 --env-file .env -v "$PWD/uploads:/app/uploads" trip-expense-backend
```

Photos live on the mounted volume, outside the image. Inside a container,
`127.0.0.1` is the container itself, so for a database on the same computer use
`host.docker.internal` in `MONGODB_URI`.

## How the code is arranged

```
src/
├── app.js, server.js, routes.js
├── config/      env (checked at boot), database, constants
├── middleware/  requestId, requestLogger, authenticate, tripAccess,
│                expenseAccess, validate, rateLimit, upload, errorHandler
├── modules/     auth, users, trips, members, invites, attachments,
│                expenses, history, balances, settlements, reports, geocode, health
├── providers/   storage/ (local), geocoder/ (nominatim), email/ (file, smtp),
│                push/ (none)
└── shared/      ApiError, respond, paginate, transaction, money, crypto,
                 logger, schemas
```

Rules the layout depends on:

1. **Route → controller → service → model.** Controllers read `req` and call
   `respond`; they hold no business rules. Services never touch `req` or `res`.
2. **Modules talk through services**, never another module's model.
3. **Outside services sit behind a provider.** Swapping local photos for S3 is
   one entry in `providers/storage/index.js`.
4. **Calculations are plain functions.** `expenses/split.js`,
   `balances/balance.js`, `settlements/plan.js` and `reports/summary.js` take
   data in and give data out — no database, no async.
5. **No local state**, with one noted exception: the one-request-per-second
   queue in `providers/geocoder/nominatim.js`.

`trips/trip.dashboard.js` composes endpoints 13 and 14 from three modules. It
sits outside `trip.service` so that the trip and expense services never import
each other.

### Responses

```json
{ "success": true, "data": { } }
{ "success": true, "data": [], "meta": { "page": 1, "limit": 20, "total": 37 } }
{ "success": false, "error": { "code": "VALIDATION_ERROR", "message": "...", "fields": { } } }
```

`middleware/errorHandler.js` is the only place that writes an error body. Every
failing path throws an `ApiError`. Every response body comes from a presenter,
so `passwordHash`, `refreshTokenHash` and `storageKey` have no path to a client;
all three are `select: false` on their models as well.

## Things worth knowing before you change this

- **`sanitizeFilter` is on globally.** It wraps _every_ operator object in
  `$eq`, including ones this code writes, so an intended operator must say so
  with `mongoose.trusted({ $ne: ... })`. Dropping that wrapper turns a working
  query into a 400. `tests/mongoSafety.test.js` pins both halves of this.
- **Express 5**: `req.query` cannot be assigned, which is why `validate` writes
  to `req.valid`. Wildcard routes must be named (`'/*splat'`). Async handlers
  that reject reach the error handler on their own.
- **Zod 4**: `.default({})` on an object is returned verbatim and skips the
  field defaults inside it. Use `.prefault({})` when a request may carry no body
  at all.
- **sharp** strips EXIF, including GPS, simply by re-encoding, which is also
  what proves the bytes really are an image. The capture time is read out
  _before_ that, by `attachments/exifCapturedAt.js`, and stored alongside
  `capturedAtSource` so it is never mistaken for proof.
- **`identify` must stay ahead of the request limiter.** It fills in `req.user`
  without refusing anything, which is the only reason the limiter can count per
  user; `authenticate` is still the only gate on a private route. Move it after
  the limiter and five friends on one hotel's Wi-Fi silently share one
  allowance. Photo file requests are exempt from the count, since viewing a trip
  costs one per thumbnail and each is already signature-gated.
- **An archived trip is read only.** `GET` and `HEAD` work exactly as before;
  every other method is refused with 409. The rule lives in `tripAccess` and
  `expenseAccess`, and is repeated in `attachment.service.remove` and
  `settlement.service.cancel` because those two routes are addressed by their
  own document's id and never pass through either middleware. The membership
  check still runs first, so an outsider gets 404 and never learns that an
  archived trip exists.
- **Timeline dates belong to a time zone.** `from` and `to` are calendar days in
  whatever `?tz=` names, defaulting to UTC. Without it, an expense recorded at
  02:00 in India falls under the previous day. `shared/timezone.js` does the
  conversion with `Intl` alone, correcting the offset twice so daylight-saving
  boundaries land correctly.
- **Notifications are rows, not pushes.** They are saved in the same transaction
  as the change they describe, which is why `notify` takes the caller's
  `session`. The push provider is only a second delivery route on top, it runs
  _after_ the transaction commits, and a failure there is logged rather than
  thrown — the notification is already stored and endpoint 48 will show it.
  `PUSH_DRIVER=none` does not mean notifications are off.
- **The order of the entries handed to `notify` matters.** It keeps the first
  entry per recipient and drops the rest, which is how one person ends up with
  one notification per event however many rules match. `expenseEntries` lists
  the payer first on purpose, because that entry carries the extra facts.
- **`notify` takes the trip's members, it does not look them up.** That is what
  keeps the notifications module a leaf: the member service raises events of its
  own, so the two cannot import each other. The same list carries each member's
  `muted` flag and `status`, which is how muting and the current-members-only
  rule are applied in one place.
- **`urgent` is the only way past a mute**, and `alsoNotify` the only way to
  reach somebody who is no longer a member. Both exist for the handful of
  exceptions in API.md §3.8; neither grants any access to the trip.
- **What the app shows is copied onto the notification**, not joined on read —
  trip name, who acted, the description and the amount. That is why one about a
  deleted expense still reads correctly.
- **A sign-in code is only as safe as its limits.** Six digits is a million
  guesses, which is acceptable _because_ a code dies after five wrong attempts
  and after ten minutes, and because two rate limiters sit in front of the
  routes. Raising the attempt cap or the lifetime without thinking about that
  trade is how this becomes guessable.
- **Money is integer paise everywhere.** ₹500 is `50000`. Percentages become
  integer basis points before any arithmetic.
- **The settlement plan is a sort-once two-pointer sweep.** A max-heap that
  re-sorts after each transfer gives a different, also-valid plan and will not
  match the documented output.

## Tests

```
tests/          boot, system, auth, loginOtp, users, trips, members, invites,
                attachments, cover, expenses, confirmDispute, history,
                notifications, archived, geocode, balances, journey,
                rateLimitKey, mongoSafety
src/**/*.test.js  split, balance + plan, EXIF reader, time zones, logger redaction
```

Three layers, as PLAN.md §6 asks: unit for the calculations, API for every
endpoint (success, bad input, unauthenticated, non-member, wrong role), and one
full journey from register to settled. The four invariants are property-tested
over thousands of random values:

1. Shares always add up to exactly the expense amount.
2. Every trip's nets always add up to exactly 0.
3. After the suggested repayments, everyone is at 0.
4. The same `clientId` twice — including two requests in flight at once —
   creates exactly one expense.

## One note on the spec

`BACKEND_AGENT_PROMPT.md` §8 lists "Added by: Kshitiz" for expenses 2–5, and
then says those four are `confirmed` "(payer and recorder are the same person)".
Both cannot hold: under `API.md` §3.5 rule 6 with
`requirePayerConfirmation: false`, an expense whose payer is not its recorder is
`recorded`, not `confirmed`. The seed follows the **status** sentence, which
also matches the wireframe's own data, so expenses 2–5 are recorded by the
person who paid. Balances and the settlement plan are unaffected either way —
§8 says as much.

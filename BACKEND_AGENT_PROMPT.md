# Implementation brief: Trip Expense & Proof Tracker backend (Phase 1 MVP)

You are implementing the backend for an existing, fully-specified product. The specs are written
and approved. **Do not redesign them, do not interview me, do not propose alternatives.** Build what
is written, in the order written, and prove each step works before starting the next.

---

## 0. Mission

Create a `backend/` folder inside this repository and implement the **Phase 1 MVP** of the
Trip Expense & Proof Tracker REST API: Node.js 24 + Express 5 (JavaScript, ES modules) + MongoDB
(Mongoose), covering **Steps 1 through 6** of `PLAN.md`.

**Working directory:** the folder containing this file.
**Target folder:** `./backend/` (create it; it does not exist yet).

**Phase 1 endpoint set (24 endpoints), numbered as in `API.md`:**

| Group | Endpoint numbers |
|---|---|
| System | 53 |
| Auth | 1, 2, 3, 4 |
| Users | 7, 8, 9, 10, 11 |
| Trips | 12, 13, 14, 15, 16 |
| Members & invites | 17, 18, 19, 20, 21, 22, 23, 24, 25 |
| Attachments | 26, 27, 28 |
| Expenses | 30, 31, 32, 33, 34 |
| Balances & settlements | 40, 41, 42, 43, 44 |
| Reports | 45 |
| Location | 54 |

**Explicitly out of scope** (do not build, do not stub endpoints for): 5, 6, 29, 35, 36, 37, 38, 39,
46, 47, 48, 49, 50, 51, 52. No Redis, no BullMQ, no push notifications, no email provider, no PDF or
Excel export, no OCR, no multi-currency conversion.

**One exception, and it is mandatory:** write `expenseHistory` entries from day one (on `created`,
`edited`, `deleted`), even though the history *endpoint* (39) is Phase 2. `PLAN.md` Step 5 and
`API.md` §6 both require this. History must be written inside the same transaction as the change.

---

## 1. Read these first, in this order

Everything you need is already in the repository. Read all four before writing any code.

1. **`API.md`** — the API contract. Request shapes, response shapes, error codes, status codes,
   permissions, fixed enum values, MongoDB collections and indexes. **This is the single source of
   truth for behaviour.** If your implementation and `API.md` disagree, `API.md` wins.
2. **`PLAN.md`** — the build order, folder structure, layering rules, security checklist, logging
   rules, testing strategy and definition of done. **This is the single source of truth for
   structure and process.**
3. **`trip-expense-wireframe.html`** — the clickable UI prototype. Open the JS near the top (the
   `seed()` method) to see the exact reference dataset. Use it to understand what each screen needs.
4. **`trip_expense_proof_tracker_product_proposal.pdf`** — product context: why `paidBy` and
   `addedBy` are separate, why proof is mandatory, why metadata is context and not proof.

**The product promise, which every design choice must serve:**
> "Every expense has a person, a place, a time and proof."

---

## 2. Locked decisions — do not revisit

These are settled. Do not ask about them and do not substitute your own preference.

| Area | Decision |
|---|---|
| Language | JavaScript, ES modules (`"type": "module"`). **No TypeScript.** |
| Runtime | Node.js 24 LTS. Set `"engines": { "node": ">=24" }`. |
| Framework | Express 5 |
| Database | MongoDB + Mongoose. Dev/prod on MongoDB Atlas (transactions need a replica set). |
| Validation | Zod, strict mode on every schema |
| Passwords | argon2 (argon2id) |
| Tokens | jsonwebtoken. Access 15 min, refresh 30 days, refresh rotates on every use. |
| Security | helmet, cors, express-rate-limit (in-memory store is fine for Phase 1) |
| Uploads | multer (memory storage) + sharp |
| Logging | pino + pino-http |
| Tests | Vitest + Supertest + mongodb-memory-server |
| Code quality | ESLint + Prettier |
| Money | **Integer paise everywhere.** ₹500 is `50000`. No floats, no `Decimal`, no currency strings. |
| Photo storage | Provider interface with a **local filesystem** implementation for Phase 1. S3 implementation is a later swap — write the interface so it is a one-line config change, but do not implement S3 now. |
| Geocoding | Nominatim (OpenStreetMap), free, behind a provider interface, with a cache collection and a global 1-request-per-second queue. |
| Payer confirmation | `requirePayerConfirmation` defaults to **`false`** in Phase 1, because the confirm endpoint (36) is Phase 2. Still store the field on the trip and still implement the status rule from `API.md` §3.5 rule 6. |
| Port | 5000. Base path `/api/v1`. |

---

## 3. Folder structure

Use **exactly** the tree in `PLAN.md` §2, minus the Phase 2 folders (`notifications/`, `devices/`,
`jobs/`, `providers/email/`, `providers/push/`). Create a folder only when the step that needs it
arrives — do not pre-create empty folders.

Obey the layering rules in `PLAN.md` §2 without exception:

1. **Route → controller → service → model.** Controllers read `req` and call `respond`; they contain
   zero business rules. Services never touch `req` or `res` and never import Express.
2. **Modules talk through services**, never through another module's model. `balances` imports
   `expense.service.js`, never `expense.model.js`.
3. **Outside services sit behind a provider** (`providers/storage`, `providers/geocoder`).
4. **Calculations are plain functions.** `split.js`, the balance reducer and the settlement planner
   take data in and return data out. No database access, no async, no imports from `modules/`.
5. **No local state.** Nothing that matters lives in a module-level variable (the geocode rate-limit
   queue is the one tolerated exception in Phase 1; note it in a comment).

---

## 4. Cross-cutting contracts — build these in Step 1, then reuse

Everything in `PLAN.md` §3 is written once and imported everywhere. If you find yourself writing a
`try/catch`, a permission check or a response wrapper inside a controller, you have skipped a shared
helper. Required shared pieces:

`ApiError`, `errorHandler`, `respond`, `validate(schemas)`, `paginate`, `withTransaction`,
`money.js`, `crypto.js`, `logger.js`, `requestId`, `requestLogger`, `authenticate`, `tripAccess`,
`rateLimit`, `upload`.

Use the code sketches in `PLAN.md` §3 verbatim as the starting shape for `ApiError`,
`validate` and `withTransaction`.

### Response formats — never deviate

```json
{ "success": true, "data": { } }
{ "success": true, "data": [], "meta": { "page": 1, "limit": 20, "total": 37 } }
{ "success": false, "error": { "code": "VALIDATION_ERROR", "message": "...", "fields": { } } }
```

`errorHandler` is **the only place in the codebase that writes an error response.** Every error path
throws an `ApiError`; nothing else sends a 4xx or 5xx body.

### Presenters

Every response body is produced by a presenter function. Models are never serialised directly.
`passwordHash`, `refreshTokenHash` and `storageKey` must be structurally incapable of reaching a
response. Write one test that asserts this.

---

## 5. Known pitfalls — handle these deliberately

These will bite you if you write the code from memory. Verified against current docs.

**Express 5**
- `req.query` is a **getter and cannot be assigned**. This is why `validate` writes cleaned values to
  `req.valid.query`, not back onto `req.query`. Never mutate `req.query`, `req.params` or `req.body`.
- The default query parser changed from `extended` to `simple`. Keep flat query params only.
- Wildcard routes **must be named**: `app.use('/*splat', notFoundHandler)`. Bare `'*'` throws at
  startup with a `path-to-regexp` error. This is the most common Express 5 upgrade failure.
- Async handlers that reject are forwarded to the error handler automatically. Do **not** install
  `express-async-errors` and do not wrap handlers in try/catch just to call `next(err)`.

**MongoDB / Mongoose**
- Transactions require a replica set. Atlas provides one. A plain local `mongod` does not — if you
  run MongoDB locally you must start it as a single-node replica set.
- `mongodb-memory-server` must be started with a **replica set** config, or every
  `withTransaction` call fails in tests. Configure this once in `tests/setup.js`.
- Turn on `mongoose.set('sanitizeFilter', true)` as a second layer behind strict Zod schemas.
- Index `addedBy + clientId` is **unique** — idempotency is scoped per user, not globally. Rely on
  the duplicate-key error (code `11000`) to detect a retry; do not "check then insert", which races.

**sharp**
- Re-encode every uploaded image through sharp. This is what strips EXIF (including GPS) and what
  guarantees the bytes really are an image. Read any `capturedAt` out of the metadata **before**
  re-encoding, and store it in a separate field flagged as untrusted.
- Validate the real file contents, never the filename or the client-declared MIME type.

---

## 6. Build order and per-step gates

Follow `PLAN.md` §7 Steps 1–6. **Finish and verify each step before starting the next.** After every
step, run lint + the full test suite and report the result before continuing.

| Step | Scope | Gate — do not proceed until this is observed |
|---|---|---|
| 1 | Project setup, shared helpers, middleware, `/health` | `/health` returns 200 with DB status; an unknown URL returns the standard error envelope; deleting a required `.env` key stops boot with a clear message naming the key |
| 2 | Auth + users (1, 2, 3, 4, 7, 8, 9) | Refresh rotates; **replaying a used refresh token kills the whole session family**; wrong password and unknown account return byte-identical 401 responses |
| 3 | Trips, members, invites (10, 12–25) | A second user joins by invite; a non-member receives **404, never 403**, on every trip route; creating a trip adds its admin in one transaction; a trip can never drop to zero admins |
| 4 | Attachments (26, 27, 28) | A text file renamed `.jpg` is refused; GPS EXIF is absent from the stored file; a signed URL fails after it expires |
| 5 | Expenses (11, 30, 31, 32, 33, 34, 54) | An expense with no `attachmentIds` is refused; the same `clientId` sent twice yields one expense and a 200 on the second call; a stale `version` on PATCH returns 409; every create/edit/delete wrote a history entry |
| 6 | Balances, settlements, summary (40–45), seed script | **The seed trip reproduces the exact numbers in §8 below** |

Write `split.js` and its unit tests **before** the expense model (`PLAN.md` Step 5, first bullet).
Write the balance and settlement-plan functions and their tests before their endpoints.

---

## 7. The load-bearing math — implement exactly as specified

These three calculations are the product. Get them wrong and everything above them is worthless.
All three are pure functions over integer paise.

### 7.1 Splits (`modules/expenses/split.js`)

| Method | Input per participant | Rule |
|---|---|---|
| `equal` | `userId` | `base = floor(amount / n)`; distribute the remaining `amount - base*n` paise **one each to the first participants in the submitted order** |
| `amount` | `userId`, `amount` | Must sum to the total, else `400 SPLIT_MISMATCH` |
| `percent` | `userId`, `percent` | Max 2 decimals. Must sum to 100, else `400 SPLIT_MISMATCH`. **Convert percent to integer basis points (`percent × 100`) before any arithmetic — never multiply paise by a float.** `share = floor(amount × bp / 10000)` for every participant except the last, who receives `amount − sum(others)`. |

**Invariant, enforced by a property test over many random amounts and participant counts:**
`sum(shares) === amount`, exactly, always.

### 7.2 Balances (endpoint 40)

```
net = paid − share + repaymentsSent − repaymentsReceived
```

- `paid` = sum of `amount` over non-deleted expenses where the member is `paidBy`.
- `share` = sum of that member's embedded share over non-deleted expenses.
- Soft-deleted expenses (`deletedAt != null`) and cancelled settlements (`status: "cancelled"`) are
  excluded from both.
- A positive `net` means the person is owed money.
- Members whose status is `left` still appear, with their historical figures intact.

**Invariant, property-tested:** every trip's `net` values sum to exactly `0`.

### 7.3 Settlement plan (endpoint 41) — read this twice

The documented expected output in `API.md` §3.6 is produced by a **sort-once two-pointer** sweep.
A max-heap that re-sorts after each transfer produces a *different, also-valid* plan and will fail
the acceptance test. Implement it this way:

1. Compute every member's `net`. Discard zeros.
2. `creditors` = positive nets, sorted **descending by amount**, ties broken by `userId` ascending.
3. `debtors` = negative nets, sorted **descending by absolute amount**, ties broken by `userId`
   ascending.
4. Walk both lists with two pointers. Repeatedly transfer
   `min(remainingCredit, remainingDebt)` from the current debtor to the current creditor, advance
   whichever side reaches zero, and **never re-sort**.
5. Emit `{ from: { id, name }, to: { id, name }, amount }` in the order generated.

**Invariant, property-tested:** applying every suggested transfer leaves all nets at exactly `0`,
and the plan never exceeds `members − 1` transfers.

---

## 8. Seed script and acceptance numbers

`scripts/seed.js` loads the reference **Manali Trip 2026** from the wireframe. These numbers come
from `trip-expense-wireframe.html`, reconcile exactly with the worked example in `API.md` §3.6, and
are the acceptance target named in `PLAN.md` §6.

**Trip:** `Manali Trip 2026` · Manali, Himachal Pradesh · `2026-12-26` to `2026-12-29` · `INR` ·
`requirePayerConfirmation: false` · owner Kshitiz.

**Members (5, all `active`):** Kshitiz (admin), Sagar, Rahul, Aman, Mohit.

**Expenses — all five split `equal` across all five members, all on 2026-12-26 (IST), each with one
attachment:**

| # | Description | Amount (paise) | Category | Method | Paid by | Added by | Local time | Place | Lat, Lng (±m) | Photo source |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Hotel booking | 500000 | `stay` | `card` | Kshitiz | Rahul | 09:30 | Mall Road, Manali | 32.2396, 77.1887 (18) | camera |
| 2 | Breakfast | 60000 | `food` | `upi` | Sagar | Kshitiz | 11:15 | Mall Road, Manali | 32.2432, 77.1892 (10) | camera |
| 3 | Petrol | 120000 | `travel` | `card` | Rahul | Kshitiz | 13:30 | Kullu | 31.9579, 77.1095 (15) | **gallery** |
| 4 | Paragliding | 250000 | `activities` | `cash` | Aman | Kshitiz | 16:00 | Solang Valley | 32.3166, 77.1571 (20) | camera |
| 5 | Dinner | 50000 | `food` | `upi` | Sagar | Kshitiz | 20:42 | Old Manali | 32.2530, 77.1780 (12) | camera |

All five use `location.source: "gps"`. Equal split of each amount across 5 members divides evenly,
so no remainder distribution occurs in the seed — the remainder path is covered by unit tests, not
by the seed.

**`GET /trips/:tripId/balances` must return exactly:**

```json
{
  "currency": "INR",
  "totalSpent": 980000,
  "disputedCount": 0,
  "members": [
    { "name": "Kshitiz", "paid": 500000, "share": 196000, "net":  304000 },
    { "name": "Sagar",   "paid": 110000, "share": 196000, "net":  -86000 },
    { "name": "Rahul",   "paid": 120000, "share": 196000, "net":  -76000 },
    { "name": "Aman",    "paid": 250000, "share": 196000, "net":   54000 },
    { "name": "Mohit",   "paid":      0, "share": 196000, "net": -196000 }
  ]
}
```

**`GET /trips/:tripId/settlements/plan` must return exactly these four transfers, in this order:**

```
Mohit → Kshitiz  196000
Sagar → Kshitiz   86000
Rahul → Kshitiz   22000
Rahul → Aman      54000
```

If your plan has the right total but a different order or pairing, your settlement algorithm is a
re-sorting heap. Go back to §7.3.

**Expense statuses in the seed**, per `API.md` §3.5 rule 6 with `requirePayerConfirmation: false`:
Hotel booking is `recorded` (Rahul recorded Kshitiz's payment); the other four are `confirmed`
(payer and recorder are the same person). Status does not affect balances.

Seeding must be **idempotent** — running `npm run seed` twice leaves the same single trip, not two.

---

## 9. Security and logging — non-negotiable

Work through **every applicable checkbox in `PLAN.md` §4** that belongs to Phase 1, and implement
`PLAN.md` §5 exactly. The ones most often skipped, called out so you do not skip them:

- `addedBy` and the acting user come from the **token only**. If a request body contains `addedBy`,
  the strict Zod schema rejects the request.
- Zod schemas use `.strict()` everywhere. Unknown keys are a `400`, not a silent drop. This is also
  the primary defence against injected Mongo operators such as `{"$gt": ""}`.
- Non-members get **404** on trip resources, never 403 — a 403 confirms the trip exists.
- For `/expenses/:id`, `/attachments/:id` and `/settlements/:id`, load the document, resolve its
  trip, then run the membership check. Never trust an id alone.
- JSON body limit 100 KB. Upload limit one file, 10 MB, with a pixel-dimension cap.
- Serve photos only through signed links that expire in 10 minutes. No public bucket, no static dir.
- Escape and length-limit `search` text before it reaches a regex.
- Apply the full rate-limit table in `PLAN.md` §4 ("Request limits").
- The shared logger redacts passwords, tokens, `Authorization` headers, bodies, invite codes, signed
  URLs, exact GPS, emails and phone numbers. **Write a test that asserts the redaction works** —
  `PLAN.md` §5 requires it.
- Every response carries `X-Request-Id`, and that id appears in the request's log line.
- `expenseHistory` is written in the same transaction as the change it records. No code path anywhere
  updates or deletes a history document.

---

## 10. Testing

Per `PLAN.md` §6, three layers:

- **Unit** — splits, rounding, balances, settlement plan. Include the property tests named in §7.
- **API** — for each endpoint: success, bad input, unauthenticated, non-member, wrong role.
- **Journey** — register → create trip → invite → accept → upload photo → add expense → timeline →
  balances → settlement plan → record settlement → balances again.

Plus the four invariants from `PLAN.md` §6, tested with many random values:

1. Shares always sum to exactly the expense amount.
2. All nets in a trip always sum to exactly 0.
3. After every suggested repayment, everyone is at 0.
4. **The same `clientId` sent twice — including two concurrent in-flight requests — creates exactly
   one expense.** Test the concurrent case with `Promise.all`, not two sequential calls.

Tests run against `mongodb-memory-server` configured as a replica set. No test may require a network
connection or a real Atlas cluster.

---

## 11. How to work

1. **Plan first.** Before writing code, produce a short step-by-step todo list covering Steps 1–6 and
   show it to me. Then execute it.
2. **One step at a time.** Complete a step, run `npm run lint && npm test`, report the result, then
   start the next. Do not run ahead.
3. **Ground every claim in output you actually ran.** "Should work" is not a result. If tests fail,
   paste the failure. If you did not run something, say you did not run it.
4. **If the specs genuinely conflict**, stop and tell me, with both file references and your
   recommendation. Do not silently pick one. `API.md` wins on behaviour, `PLAN.md` wins on structure.
5. **Smallest correct change.** No extra abstraction layers, no helper for a one-time operation, no
   defensive handling of impossible states, no dependencies beyond the list in §2.
6. **No placeholders.** No `TODO`, no stubbed endpoint returning fake data, no commented-out code.
   Every Phase 1 endpoint listed in §0 is fully implemented and tested when you are done.

---

## 12. Definition of done

Phase 1 is complete when **all** of these are observed, not asserted:

- [ ] All 24 Phase 1 endpoints implemented and matching `API.md` request/response shapes exactly
- [ ] Every item in `PLAN.md` §9 ("Definition of done") holds for every endpoint
- [ ] `npm run lint` exits 0
- [ ] `npm test` passes, with coverage of all three test layers and all four invariants
- [ ] `npm run seed` loads the Manali trip idempotently
- [ ] `GET /trips/:tripId/balances` and `GET /trips/:tripId/settlements/plan` return **exactly** the
      values in §8 — paste the real response bodies as evidence
- [ ] The full journey works end to end against a running server, driven by real HTTP calls
      (`curl` or Supertest), not by reading the code
- [ ] `.env.example` lists every setting with no real values; `.gitignore` excludes `.env`,
      `uploads/` and `node_modules/`
- [ ] `README.md` in `backend/` explains setup, env vars, how to run, how to test, how to seed
- [ ] `Dockerfile` builds

## 13. Report back with

1. A tree of what you created
2. The `npm run lint` and `npm test` output
3. The actual JSON from the balances and settlement-plan endpoints on the seeded trip
4. Any spec conflict you hit and how you resolved it
5. Anything deliberately left for Phase 2, with the reason

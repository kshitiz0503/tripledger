# Backend plan: Trip Expense & Proof Tracker

How we build the backend from an empty folder to a live, secure API.
[API.md](API.md) says **what** each endpoint does. This file says **how and in what order** we build it. Numbers like "endpoint 30" refer to API.md.

- [1. Technology](#1-technology)
- [2. Folder structure](#2-folder-structure)
- [3. Write once, reuse everywhere](#3-write-once-reuse-everywhere)
- [4. Security](#4-security)
- [5. Logs](#5-logs)
- [6. Testing](#6-testing)
- [7. Build steps, start to finish](#7-build-steps-start-to-finish)
- [8. Growing later](#8-growing-later)
- [9. Definition of done](#9-definition-of-done)

---

## 1. Technology

| Need | Choice | Why |
|---|---|---|
| Runtime | Node.js 24 LTS, JavaScript (ES modules) | Long-term support |
| Web framework | Express 5 | Sends errors from async functions to the error handler by itself |
| Database | MongoDB Atlas with Mongoose | Atlas supports transactions without extra setup |
| Validation | Zod | One schema checks and cleans each request |
| Passwords | argon2 | Strong, slow-to-crack password hashing |
| Tokens | jsonwebtoken | Short-lived access tokens |
| Security | helmet, cors, express-rate-limit | Headers, allowed origins, request limits |
| Uploads | multer, sharp | Receive photos, then check, shrink and clean them |
| Logs | pino, pino-http | Fast, structured JSON logs |
| Tests | Vitest, Supertest, mongodb-memory-server | Test real requests against a temporary database |
| Code quality | ESLint, Prettier | One consistent style |

**Added in Phase 2:** Redis with BullMQ (background jobs), Firebase Admin (push), an email provider, pdfkit and exceljs (exports).

**Starting assumptions:** password login, photos in a local folder during development, and MongoDB Atlas.

---

## 2. Folder structure

Code is grouped **by feature**. Everything about expenses is in one folder, so adding a feature means adding a folder, not editing ten places.

```text
backend/
├── src/
│   ├── server.js                 Starts and stops the server
│   ├── app.js                    Builds the Express app (no listening, so tests can use it)
│   ├── routes.js                 Connects every module under /api/v1
│   │
│   ├── config/
│   │   ├── env.js                Reads and checks .env; stops the app if a value is missing
│   │   ├── database.js           MongoDB connection
│   │   └── constants.js          Categories, statuses, roles, limits
│   │
│   ├── middleware/
│   │   ├── requestId.js          Gives each request an id
│   │   ├── requestLogger.js      Logs each request
│   │   ├── authenticate.js       Checks the token, sets req.user
│   │   ├── tripAccess.js         Checks trip membership and role
│   │   ├── validate.js           Checks the request against a Zod schema
│   │   ├── rateLimit.js          Request limits
│   │   ├── upload.js             Photo upload limits
│   │   └── errorHandler.js       The only place that sends error responses
│   │
│   ├── modules/
│   │   ├── auth/
│   │   ├── users/
│   │   ├── trips/
│   │   ├── members/
│   │   ├── invites/
│   │   ├── attachments/
│   │   ├── expenses/
│   │   │   ├── expense.routes.js        URLs and middleware
│   │   │   ├── expense.controller.js    Reads the request, sends the response
│   │   │   ├── expense.service.js       Business rules
│   │   │   ├── expense.model.js         MongoDB schema and indexes
│   │   │   ├── expense.validation.js    Zod schemas
│   │   │   ├── expense.presenter.js     Shapes the JSON sent back
│   │   │   ├── split.js                 Split calculations (no database)
│   │   │   └── expense.test.js
│   │   ├── history/
│   │   ├── balances/             Calculated, so no model
│   │   ├── settlements/
│   │   ├── reports/
│   │   ├── geocode/
│   │   ├── notifications/        Phase 2
│   │   └── devices/              Phase 2
│   │
│   ├── providers/                Outside services, each behind one simple interface
│   │   ├── storage/              local.js, s3.js, index.js
│   │   ├── geocoder/             nominatim.js, index.js
│   │   ├── email/                Phase 2
│   │   └── push/                 Phase 2
│   │
│   ├── jobs/                     Background work (Phase 2)
│   │
│   └── shared/
│       ├── ApiError.js           One error type
│       ├── respond.js            One success format
│       ├── paginate.js           One paging helper
│       ├── transaction.js        One transaction helper
│       ├── money.js              Paise calculations
│       ├── crypto.js             Random codes, hashing, signed links
│       └── logger.js             The shared logger
│
├── tests/                        Test setup, data builders, full user journeys
├── scripts/seed.js               Loads the sample Manali trip
├── uploads/                      Local photos (never committed)
├── .env.example                  Every setting, without real values
├── .gitignore
├── Dockerfile
└── package.json
```

### Rules that keep it scalable

1. **Each layer has one job.** Route → controller → service → model. Controllers contain no business rules, and services never touch `req` or `res`.
2. **Modules talk through services.** The balances module calls the expense service, not the expense model.
3. **Outside services sit behind a provider.** Moving from local photos to S3 changes one setting, not the expense code.
4. **Calculations are plain functions.** Splits, balances and repayment plans take data in and give data out, so they are easy to test.
5. **No local state.** Nothing important stays in memory, so we can run several copies of the server later.

---

## 3. Write once, reuse everywhere

| Repeated problem | Written once in | Used by |
|---|---|---|
| Checking request data | `validate(schema)` | Every endpoint with input |
| "Is this user logged in?" | `authenticate` | Every private endpoint |
| "Is this user in the trip? An admin?" | `tripAccess` | Every trip endpoint |
| Error responses | `ApiError` + `errorHandler` | Whole app |
| Success responses | `respond` | Every controller |
| Page, limit and total | `paginate` | Expenses, notifications, activity |
| All-or-nothing saves | `withTransaction` | Expenses, settlements, invites |
| Money and rounding | `money.js` | Splits, balances, reports |
| Recording changes | `history.service.record()` | Create, edit, confirm, dispute, comment, delete |
| Preventing double entry | `clientId` helper | Expenses, settlements |
| Allowed values | `constants.js` | Models and validation |

### Example: the shared pieces

```js
// shared/ApiError.js
export class ApiError extends Error {
  constructor(status, code, message, fields) {
    super(message);
    this.status = status;
    this.code = code;
    this.fields = fields;
  }
  static notFound(what = 'Item') { return new ApiError(404, 'NOT_FOUND', `${what} not found.`); }
  static forbidden() { return new ApiError(403, 'FORBIDDEN', 'You are not allowed to do this.'); }
}
```

```js
// middleware/validate.js
// Express 5 makes req.query read-only, so clean values go in req.valid.
export const validate = (schemas) => (req, res, next) => {
  req.valid = {};
  for (const part of ['params', 'query', 'body']) {
    if (!schemas[part]) continue;
    const result = schemas[part].safeParse(req[part]);
    if (!result.success) {
      const fields = Object.fromEntries(result.error.issues.map((i) => [i.path.join('.'), i.message]));
      throw new ApiError(400, 'VALIDATION_ERROR', 'Check the highlighted fields.', fields);
    }
    req.valid[part] = result.data;
  }
  next();
};
```

```js
// shared/transaction.js
export const withTransaction = (work) => mongoose.connection.transaction(work);
```

### Example: what an endpoint looks like after that

```js
// expense.routes.js
router.post('/trips/:tripId/expenses',
  authenticate, validate(createExpenseSchema), tripAccess(), controller.create);

// expense.controller.js
export const create = async (req, res) => {
  const { expense, isNew } = await expenseService.create({
    trip: req.trip, userId: req.user.id, input: req.valid.body,
  });
  respond(res, isNew ? 201 : 200, presentExpense(expense));
};
```

No repeated `try/catch`, permission checks or response formatting. A new endpoint needs only its own rule.

---

## 4. Security

### Login and sessions

- [ ] Hash passwords with argon2id. Never store or log the original.
- [ ] Access tokens last 15 minutes. Allow only the expected signing algorithm when checking them.
- [ ] Refresh tokens are long random values. Store only their hash, and replace them on every use.
- [ ] If an already-used refresh token appears again, end that whole login session, because it may be stolen.
- [ ] Changing or resetting a password ends the user's other sessions.
- [ ] Reset links work once and expire after 30 minutes.
- [ ] Give the same answer for "wrong password" and "no such account".
- [ ] The app stores tokens in the phone's secure storage (Keychain or Keystore).

### Who can see what

- [ ] Every trip endpoint goes through `tripAccess`. Non-members get 404, so they cannot tell that a trip exists.
- [ ] For `/expenses/:id`, `/attachments/:id` and `/settlements/:id`, load the item, find its trip, then check membership.
- [ ] Take `addedBy` and the current user from the token only, never from the request body.
- [ ] Return data through presenters, so fields such as `passwordHash` can never leak.

### Input

- [ ] Zod schemas are strict: unknown fields are refused. This also stops MongoDB operators such as `{"$gt": ""}` from getting in.
- [ ] Turn on Mongoose `sanitizeFilter` as a second layer.
- [ ] Escape search text before using it in a regular expression, and limit its length.
- [ ] Limit JSON bodies to 100 KB.
- [ ] In Excel exports, write user text as plain text so it cannot run as a formula.

### Photos

- [ ] Allow one file of up to 10 MB, and limit pixel dimensions.
- [ ] Check the real file contents, not just the name or declared type.
- [ ] Re-save every image with sharp. This removes hidden metadata, including GPS, and anything disguised as an image.
- [ ] Read the capture time first, if the app did not send it, and store it separately.
- [ ] Use random file names. Never use the name the user sent.
- [ ] Keep photos private and serve them through signed links that expire after 10 minutes.

### Request limits

| Where | Starting limit |
|---|---|
| Whole API | 300 requests per 15 minutes per user, or per IP if not logged in |
| Login | 10 failed tries per 15 minutes, per account and IP |
| Register, forgot password | 5 per hour per IP |
| Invite preview | 30 per 15 minutes per IP |
| Photo upload | 60 per hour per user |
| Address lookup | 30 per hour per user, plus the 1 per second limit for the whole app |

### Server and secrets

- [ ] HTTPS only in production, with helmet security headers.
- [ ] CORS allows only our own web addresses. Mobile apps do not use CORS, so it is not a login check.
- [ ] Set `trust proxy` to match the hosting, or IP limits will not work properly.
- [ ] Keep secrets in `.env` locally and in the host's secret settings when live. Never commit them.
- [ ] Use different secrets and databases for development, testing and production.
- [ ] Give the app's database user access to its own database only, and restrict which addresses can connect.
- [ ] In production, never send stack traces to users.
- [ ] Run `npm audit` and a secret scan on every push.
- [ ] Turn on database backups, and test restoring one before launch.

### Privacy

- [ ] Read location once per expense. No background tracking.
- [ ] Decide how long to keep data, and how account deletion works when other members still need the trip record.

---

## 5. Logs

There are three kinds, each for a different reader.

| Log | Answers | Where |
|---|---|---|
| **App log** | "What went wrong, and how slow was it?" | pino, JSON output |
| **Expense history** | "Who changed this expense, and why?" | `expenseHistory` collection, shown in the app |
| **Security log** | "Is someone attacking us?" | pino, marked `type: "security"` |

### App log

Each request gets one line:

```json
{
  "level": "info",
  "time": "2026-12-27T04:35:00.000Z",
  "requestId": "b1f0c2",
  "userId": "665f...01",
  "method": "POST",
  "route": "/api/v1/trips/:tripId/expenses",
  "status": 201,
  "durationMs": 84
}
```

The `requestId` also goes back in the `X-Request-Id` header. If a user reports a problem, that id finds the exact request.

| Level | Use for |
|---|---|
| `error` | Something broke and needs fixing (500 errors) |
| `warn` | Handled, but unusual: provider down, limit reached |
| `info` | Requests, start and stop |
| `debug` | Extra detail, development only |

### Security log

Failed logins, reused refresh tokens, refused access, request limits hit, password changes, role changes and member removals.

### Never log

Passwords, tokens, `Authorization` headers, request bodies, reset or invite codes, signed photo links, exact GPS, emails or phone numbers. The shared logger removes these automatically, and a test checks that it does.

### Expense history

Saved in the **same transaction** as the change, so a change can never exist without its record. The app has no code that edits or deletes history.

### Monitoring in production

- Send logs to a log service, and keep app logs for 30 days and security logs for 90 days.
- Alert when `/health` fails, 500 errors rise, or responses become slow.

---

## 6. Testing

| Type | What it covers |
|---|---|
| **Unit** | Splits, rounding, balances, repayment plan |
| **API** | Each endpoint: works, bad input, not logged in, not a member, wrong role |
| **Journey** | Register → trip → invite → photo → expense → balances → settle |

These must always be true, so we test them with many random values:

- Shares always add up to exactly the expense amount.
- All balances in a trip always add up to 0.
- After every suggested repayment is made, everyone is at 0.
- Sending the same `clientId` twice, even at the same moment, creates one expense.

The sample Manali trip from the wireframe is our reference: total ₹9,800, Kshitiz +₹3,040, Sagar -₹860, Rahul -₹760, Aman +₹540, Mohit -₹1,960.

---

## 7. Build steps, start to finish

Finish and test each step before starting the next.

### Phase 1: MVP

#### Step 1. Project setup
Endpoint 53

- [ ] Create `backend/`, start Git, add `.gitignore` before the first commit
- [ ] Install packages; set up ESLint, Prettier and Vitest
- [ ] Settings check, database connection, logger, request ids
- [ ] `ApiError`, `errorHandler`, `respond`, `validate`, `paginate`, `withTransaction`
- [ ] helmet, CORS, body limit, general request limit
- [ ] Clean shutdown: finish current requests, then close the database
- [ ] Automatic checks (lint, test, audit) on every push

**Done when:** `/health` works, a wrong URL returns our error format, and a missing setting stops the app with a clear message.

#### Step 2. Login and users
Endpoints 1, 2, 3, 4, 7, 8, 9

- [ ] `users` and `sessions` collections
- [ ] Register, log in, refresh, log out
- [ ] `authenticate` middleware and login limits
- [ ] Profile, preferences, password change

**Done when:** refresh tokens rotate, and reusing an old one ends the session.

#### Step 3. Trips, members and invites
Endpoints 10, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25

- [ ] `trips`, `tripMembers` and `invites` collections
- [ ] `tripAccess` middleware
- [ ] Creating a trip also adds its admin, in one transaction
- [ ] Invite expiry, use limits and rejoining
- [ ] A trip always keeps at least one admin

**Done when:** a second user can join by invite, and a non-member gets 404 everywhere. Trip totals show 0 until Step 5.

#### Step 4. Photos
Endpoints 26, 27, 28

- [ ] Storage provider with a local version
- [ ] Upload, check, clean and shrink
- [ ] Signed links that expire
- [ ] Daily clean-up of unused uploads, including the stored files

**Done when:** a fake image is refused, GPS metadata is gone from saved photos, and an expired link fails.

#### Step 5. Expenses
Endpoints 11, 30, 31, 32, 33, 34, 54

- [ ] Split calculations and their tests **first**
- [ ] `expenses` and `expenseHistory` collections
- [ ] Create: expense, history and photo link in one transaction
- [ ] `clientId` protection against double entry
- [ ] Timeline with search, filters and paging
- [ ] Edit with `version` and reason; soft delete with reason
- [ ] Address lookup with cache and queue
- [ ] Add real totals and latest expenses to endpoints 13 and 14

**Done when:** an expense without proof is refused, two people cannot overwrite each other, and every change appears in history.

#### Step 6. Balances, settlements and summary
Endpoints 40, 41, 42, 43, 44, 45

- [ ] Balance and repayment calculations with tests
- [ ] Record and cancel repayments
- [ ] Totals by category and person
- [ ] Seed script for the sample Manali trip

**Done when:** the results match the sample trip above exactly.

#### Step 7. First release

- [ ] Go through every box in the Security section that applies to Phase 1
- [ ] S3-compatible storage for live photos
- [ ] Dockerfile, a staging copy, then production
- [ ] HTTPS, monitoring, alerts, backups and one test restore
- [ ] Load test the timeline and balances with a large trip
- [ ] Connect the mobile app and try it on **one real trip**, as the proposal recommends

**Done when:** a real group completes a trip and settles up.

### Phase 2: Trust and reliability

#### Step 8. Verification
Endpoints 35, 36, 37, 38, 39

- [ ] Duplicate warning, confirm, dispute, comment, history
- [ ] Turn on `requirePayerConfirmation` for new trips

#### Step 9. Background jobs and notifications
Endpoints 48, 49, 50, 51, 52

- [ ] Redis and BullMQ, with retries
- [ ] Notifications saved with the expense, then pushed to phones by a job
- [ ] Move photo clean-up into a scheduled job
- [ ] Move request limits to Redis

#### Step 10. Password reset and exports
Endpoints 5, 6, 46

- [ ] Email provider and one-time reset links
- [ ] PDF and Excel trip reports

**Phase 2 is done when:** a payer gets a push message, confirms or disputes, and the recorder sees the result.

### Phase 3: Advanced

#### Step 11. Map, receipt scanning and currencies
Endpoints 29, 47

- [ ] Expenses grouped by place
- [ ] Receipt scanning as a background job. The user always checks the result.
- [ ] Multiple currencies: save the exchange rate with each expense, so old balances never move

---

## 8. Growing later

Add these when the numbers show a need, not before.

| Sign | Next step |
|---|---|
| One server is busy | Run more copies behind a load balancer. Redis limits from Step 9 must be in place. |
| Photo uploads slow the API | Phones upload straight to storage using a signed link, and a job checks and cleans the photo |
| Balances are slow on big trips | Check indexes first, then cache in Redis and clear the cache when an expense or repayment changes |
| Timeline gets slow | Switch from page numbers to "load more after this item" |
| Too many address lookups | Host Nominatim ourselves or change the provider |
| One module needs its own team or scale | Move it to a separate service. Module boundaries make this possible. |

We start with **one app, not microservices**. The proposal advises the same.

---

## 9. Definition of done

An endpoint is finished only when all of these are true:

- [ ] It matches API.md, or API.md was updated
- [ ] Input is validated, and unknown fields are refused
- [ ] Login, membership and role are checked
- [ ] Tests cover success, bad input, not logged in and not allowed
- [ ] It uses the shared helpers, with no copied code
- [ ] Its queries use an index
- [ ] Nothing private appears in logs or responses

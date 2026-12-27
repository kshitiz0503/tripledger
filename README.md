# TripLedger

An app for sharing trip expenses, with a photo as proof of each one.

| Folder | What it is |
|---|---|
| [`mobile/`](mobile/README.md) | The Flutter app for Android and iPhone |
| [`backend/`](backend/README.md) | The API: Node.js, Express and MongoDB |
| [`API.md`](API.md) | How the two talk to each other |
| [`PLAN.md`](PLAN.md) | Backend structure and build order |

## Only want to see the app?

You don't need the backend. The app has sample data built in.

```sh
git clone https://github.com/kshitiz0503/tripledger.git
cd tripledger/mobile
flutter pub get
flutter run
```

Sign in with `kshitiz@example.com` and `travel123`.

## Run everything

### 1. Install these first

| Tool | Check it with |
|---|---|
| [Node.js 24 or newer](https://nodejs.org) | `node -v` |
| [Flutter 3.50 or newer](https://docs.flutter.dev/get-started/install) | `flutter doctor` |
| [Docker Desktop](https://www.docker.com/products/docker-desktop/), for the database | `docker -v` |
| [Android Studio](https://developer.android.com/studio), or Xcode for iPhone (Mac only) | `flutter doctor` |

No Docker? See [Database without Docker](backend/README.md#database-without-docker).

### 2. Get the code

```sh
git clone https://github.com/kshitiz0503/tripledger.git
cd tripledger
```

### 3. Start the database

The first time only:

```sh
docker run -d --name tripledger-db -p 127.0.0.1:27018:27017 mongo:8 --replSet rs0
```

Wait 10 seconds, then run this once:

```sh
docker exec tripledger-db mongosh --quiet --eval "rs.initiate({_id:'rs0',members:[{_id:0,host:'127.0.0.1:27017'}]})"
```

After a restart, use `docker start tripledger-db`.

### 4. Start the backend

```sh
cd backend
npm ci
cp .env.example .env
```

Make two secret keys by running this command **twice**:

```sh
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

Open `backend/.env`. Paste one key after `JWT_ACCESS_SECRET=` and the other
after `SIGNED_URL_SECRET=`. The other values already work.

```sh
npm run seed
npm run dev
```

`seed` adds sample people and a sample trip. Leave `dev` running, and open
<http://127.0.0.1:5055/api/v1/health>. It should show `"status":"ok"`.

### 5. Start the app

Open a **second terminal** in the `tripledger` folder:

```sh
cd mobile
flutter pub get
flutter devices
```

**Android emulator:** open one from Android Studio, then run this each time the
emulator starts. If `adb` isn't found, it is in the Android SDK's
`platform-tools` folder.

```sh
adb reverse tcp:5055 tcp:5055
```

**All devices:** run the app. If it asks, choose your device.

```sh
flutter run --dart-define=DATA_SOURCE=api --dart-define=API_URL=http://127.0.0.1:5055/api/v1
```

Sign in with `kshitiz@example.com` and `travel123`. For a real phone, see
[A real phone](mobile/README.md#a-real-phone).

## If something goes wrong

| Problem | Fix |
|---|---|
| `Cannot start: the environment is not configured correctly` | The message names the setting to fix in `backend/.env` |
| The backend can't reach the database | Run `docker start tripledger-db`, and check that both commands in step 3 were run |
| `EADDRINUSE` | Port 5055 is in use. Stop the other program, or change `PORT` and `API_BASE_URL` in `.env`, and `API_URL` when you run the app |
| The app says it is offline | Check that the health page opens. On an Android emulator, run the `adb reverse` command again |
| The app shows sample data | `DATA_SOURCE=api` was missing from the `flutter run` command |
| Waiting for an emailed sign-in code | Nothing is emailed by default. Open the newest file in `backend/tmp/outbox` |

Never commit `backend/.env` or send it to anyone. Each person makes their own.

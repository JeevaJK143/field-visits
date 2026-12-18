# Field Visits

A small Flutter app for a field agent who logs shop visits on a phone with patchy signal.
You can log a visit and see today's visits. Every visit is saved on the phone first and
synced to a (fake) server in the background, and failed syncs are retried until they go through.

## Screenshots

Taken on an Android emulator (API 37).

| Today's visits | Log a visit | Saved while offline |
| --- | --- | --- |
| <img src="docs/screenshots/1-today.png" width="250" alt="Today screen: summary card and four synced visits"> | <img src="docs/screenshots/2-log-visit.png" width="250" alt="Log visit form with shop name, outcome chips and note"> | <img src="docs/screenshots/3-offline.png" width="250" alt="Offline: banner, and the new visit marked Not synced with the reason and attempt count"> |
| Every visit synced. | Outcome is one tap. | The visit is kept on the phone, marked **Not synced**, and retried. Going back online synced it (first screenshot). |

## Run it

Needs the Flutter SDK (built with 3.50, Dart 3.14) and an Android emulator or device.

```sh
flutter run        # with an emulator running
flutter test       # 2 tests (sync/retry, persistence); run on the host, no emulator needed
```

sqflite doesn't run on Flutter web or desktop, so use an Android emulator
(`flutter emulators --launch <id>`) or an Android device. The iOS project is there too,
but I only tested on Android.

### Try the offline path

1. Tap the **Online** chip in the app bar so it reads **Offline** (this simulates losing signal).
2. Log a visit. It saves straight away and shows **Not synced**, with the reason and attempt count.
3. Kill the app and open it again. The visit is still there.
4. Tap the chip back to Online, or pull to refresh. The visit shows **Synced**.

Even when online, the fake server fails about 30% of uploads, so you will
also see failures and retries without touching the chip. To change that:
`flutter run --dart-define=FAILURE_RATE=0` (never fails) or `=1` (always fails).

## Design

```
lib/
  main.dart                    wires the database, fake API, sync service and controller together
  models/visit.dart            Visit + SyncStatus (pending | synced | failed)
  data/visit_repository.dart   sqflite: the only source of truth
  sync/sync_api.dart           SyncApi interface + FakeSyncApi (latency, 30% failures, offline switch)
  sync/sync_service.dart       uploads every unsynced row, records success/failure
  state/visits_controller.dart ChangeNotifier: Today list, triggers, 30s timer
  screens/                     Today screen and Log visit form
  ui/                          shared theme, outcome/status colours and icons
```

- **Local first.** Saving writes to SQLite and returns. The form never waits on the network,
  so a visit is safe as soon as you press Save.
- **Statuses.** A new visit is `pending`. The service uploads every row that isn't `synced`.
  Success marks it `synced`. Failure marks it `failed` (shown as **Not synced**) and saves the
  error message and the attempt count. Nothing is ever deleted.
- **When it retries:** right after each save, on app start, every 30 seconds, on pull-to-refresh,
  and when the chip is switched back to Online.
- **No duplicates.** Each visit's id is a UUID made on the phone and doubles as an idempotency key.
  If an upload reaches the server but the phone never hears back, the retry overwrites rather
  than duplicates (the fake server stores by id).
- **One sync at a time.** If a sync is already running, a new trigger waits for it and asks for
  one more pass, so a visit saved mid-sync isn't left until the next 30s tick.
- **Today screen.** Shows visits from the device's local day. Unsynced visits from earlier days are
  not listed but still retry, and a line at the top says how many there are.
- Inserts only: no editing or deleting, which keeps sync free of conflicts.

## Tests

`test/sync_service_test.dart` runs the real repository against an in-memory SQLite (via
`sqflite_common_ffi`) with an API scripted to fail, fail, then succeed. It checks that the visit is
kept and marked `failed` each time, that the attempt count and error are recorded, that the
third try marks it `synced`, and that a synced visit is never uploaded again. A second test
writes a visit to a database file, closes it and reopens it, and checks the visit is still there
and still waiting to sync.

I also checked by hand on an Android emulator (API 37):
- Saved a visit while offline and saw Not synced. Killed and restarted the app: the visit was still there.
- With `FAILURE_RATE=0`, a visit saved offline synced by itself after a restart, with no
  interaction. That shows the start-up sync runs.
- With the default 30% rate, pull-to-refresh retried a failed visit and it changed to Synced.

## How I built it

I used Claude Code as the coding agent (not Codex). I had it read the brief and propose a plan,
then cut the plan down to fit an hour: three statuses only, a flat 30-second retry instead of
backoff, no connectivity package, and no editing or deleting of visits. It then built the app,
wrote the tests and checked the offline path on an emulator. After that I asked for a UI pass:
a summary card, outcome icons, a coloured app bar and outlined form fields.

## Where I stopped

The core is done. Not done: the photo stretch, a screen recording, and widget tests.
The "N older visits unsynced" line works in code but I didn't test it by hand, because that needs
a visit from an earlier day. The Online/Offline chip isn't saved, so the app always starts online.

## What I'd do next

- **The one thing I'd change:** retry on a backoff instead of a flat 30s timer. When the server is
  down, every phone retrying every 30s piles more load on it. I'd add exponential backoff with
  jitter, stored per row (`next_attempt_at`), and reset it when connectivity comes back
  (`connectivity_plus`).
- Send visits in batches rather than one request per visit.
- Background sync with `workmanager`, so visits sync even when the app isn't open.
- Tell permanent errors (e.g. a 400 validation error) apart from temporary ones, and stop retrying
  the permanent ones, with a "needs attention" state.
- More tests: the "one sync at a time" behaviour, and a widget test for the form.
- Photo of the shop front: save the file to app storage, keep its path in the row, upload it separately.

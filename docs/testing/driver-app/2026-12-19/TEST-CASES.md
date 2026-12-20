# Driver app — test cases (2026-12-19)

**Scope:** Flutter driver app 1.0.3+5 (web build, profile mode, run in the built-in browser) and the backend endpoints a driver's login token can reach.
**Oracle:** the web panel's job view (Jobs → view) and the backend rules it relies on. Where the web is silent, the source is marked "heuristic".
**Environment:** throwaway MongoDB 8.2 at `127.0.0.1:27018` (Docker/WSL broken on this PC; user chose native mongod), backend at `127.0.0.1:5055` with dummy AWS/Trakzee/SES keys and test admin logins. Nothing touches production.
**Data:** `seed.mts` (scratchpad) creates one driver per scenario, D1–D13, plus booking TRIP-T99 owned by a second client. Every write lands in the throwaway DB. Cleanup: drop the DB, stop mongod, delete its data folder.

Status values: Not Run / Pass / Fail / Blocked / Added during run.

## A. API — what a driver token can do (curl, same requests the app or an old build sends)

| ID | Record | Steps | Expected | Source | Writes | Status |
|---|---|---|---|---|---|---|
| A1 | D1 | POST /driver-app/login with correct email + password | 200, token; no password hash in the body | design spec | no | Pass |
| A2 | D1 | Login with the same email in different case (`D1.Single@...`) | Logs in (an email address is case-insensitive) | heuristic | no | Fail |
| A3 | any | Login with `{"email":{"$ne":null},"password":<shared pw>}` | 400; never logs in | security heuristic | no | Fail |
| A4 | — | Login with an unknown email vs a wrong password | Same generic 401 for both (no account probing) | security heuristic | no | Fail |
| A5 | D10 (Suspended) | Login, then GET /trips, then PATCH started | Suspended driver is refused | Driver.status field "Suspended" | yes | Fail |
| A6 | D1 | GET /driver-app/trips | Only what the driver needs; no freight amount, advance or invoice fields | heuristic (driver sees jobs only) | no | Fail |
| A7 | D3 (not approved) | GET /trips (empty), then PATCH started on T03 | Not visible ⇒ not actionable: 403/409 | getDriverTrips approval rule | yes | Fail |
| A8 | D1 | PATCH `loading` while trip not started | 409 | driverStep lock | no | Pass |
| A9 | D1 token | PATCH started on D2's booking | 403 | driverStep guard | no | Pass |
| A10 | D4 | PATCH `returning`, `completed` | 400 | user rule: return/complete on web only | no | Pass |
| A11 | D13 | Two PATCH `started` sent at the same moment | One 200, one 409; one timeline entry | web stepper moves one step at a time | yes | Fail |
| A12 | D1 | PATCH arrived with `damages:[{quantity:"2",amount:"abc"}]` | 400 with a clear message (not 500) | heuristic | yes | Fail |
| A13 | D1 | PATCH a non-offloading step carrying `deliveryOrders:[]` | POD/damages ignored outside the receipt step | web sends receipt only at last drop | yes | Fail |
| A14 | D1 token | DELETE /api/bookings/<TRIP-T99> | 403 | web: only admin, or the client that booked it | yes (deletes) | Fail |
| A15 | D1 token | GET /api/bookings/<TRIP-T99> | 403 | getBookingAttachments owner rule | no | Fail |
| A16 | D1 token | POST /api/bookings for client 2 | 403 | web: admin or client books | yes | Fail |
| A17 | D1 token | POST/PATCH/DELETE /api/routes (rate master) | 403 | Route Master is admin-only in the web | yes | Fail |
| A18 | D1 token | POST/DELETE /api/goods-types | 403 | admin master data | yes | Fail |
| A19 | D1 token | POST /api/locations | 403 | admin master data | yes | Fail |
| A20 | D1 | 30 wrong-password logins in a row | Throttled / locked | security heuristic | no | Fail |
| A21 | D11 (two active jobs) | GET /trips | Order is defined; the app shows the job the web treats as current | user rule: one truck + one driver = one job | no | Pass (order not guaranteed, see A27) |
| A22 | D6 (queued after completed) | GET /trips | T06B promoted and shown | tripContinuity | yes | Pass |
| A23 | D8 (legacy `in_transit`) | GET /trips, PATCH started | Same as web: unknown status ⇒ Trip Start next | web stepper index −1 | yes | Pass |
| A24 | D9 | Admin deletes D9; D9's token calls /me and /trips | 401 (account gone) | heuristic | yes | Fail |
| A25 | D1 | PATCH the step the driver already holds (retry after a timeout) | Idempotent 200 or a clear "already done" | heuristic | no | Fail |

## B. App in the browser (Flutter web build, profile mode)

| ID | Record | Steps | Expected screen / data | Source | Writes | Status |
|---|---|---|---|---|---|---|
| B1 | — | Open app; Sign in with empty fields; wrong password | Error box; form keeps values | login spec | no | Pass |
| B2 | D1 | Sign in | TRIP-T01, chip "Not started", truck ABZ…, Trip Start = "Tap to update" | web stepper | no | Pass (weight unit, see SPD-DRV-023) |
| B3 | D1 | Trip Start → Confirm | Trip Start Done, Reached Pickup next; DB `started`, tripStartedAt set | web stepper | yes | Pass |
| B4 | D1 | Reached Pickup → Loading → Departed → Reached | Each moves one step; labels match web | web labels | yes | Pass |
| B5 | D1 | Offloaded → receipt: submit empty POD; Cancel; then POD + damage | "Enter at least one POD number."; sheet closes; card "Trip offloaded"; DB has POD + damage | web receipt + user rule POD required | yes | Pass |
| B6 | D2 | Damage amount entered, qty blank | Kept or rejected with a message — never silently dropped | heuristic | yes | Fail |
| B7 | D2 | Add attachment (dummy S3 ⇒ upload fails), submit | Error in sheet; trip NOT moved | design: no PATCH when upload fails | no | Blocked in web build (OS file picker); upload failure confirmed at API |
| B8 | D2 | Multi-stop labels; first drop Offloaded = confirm only; last = receipt | `A · Arrived`…`D · Offloaded`; receipt only at last drop | web labels | yes | Pass |
| B9 | D4 | Sign in | Status card "Trip offloaded"; no step buttons | user rule | no | Pass |
| B10 | D5 | Sign in | Card "Returning to yard" | user rule | no | Pass |
| B11 | D7 (no stop rows) | Sign in | Steps work; Route card not blank | web treats as 1 pickup/1 drop | no | Pass |
| B12 | D9 | Sign in | "No active job" empty state | user rule | no | Pass |
| B13 | D12 | Ops moves T12 to offloading via admin API while app open; driver taps stale step | Clear message, screen refreshes to "Trip offloaded" | design Review Focus #2 | yes | Pass (message wording, see SPD-DRV-022) |
| B14 | D12 | Stop backend; pull to refresh; tap a step | Last job still shown + clear error; not "No active job" | heuristic | no | Pass |
| B15 | D13 | Backend accepts but never answers; tap a step / submit receipt | Times out with a message; driver not stuck | heuristic | no | Fail |
| B16 | D1 | Token invalidated (backend restarted with new secret) | Back to Sign in with a message | heuristic | no | Fail |
| B17 | D11 | Sign in | Shows the job the web treats as current (T11A, loading) | user rule | no | Pass (order not guaranteed) |
| B18 | D1 | Log out → confirm | Sign-in screen; refresh keeps you logged out | heuristic | no | Pass |
| B19 | D13 | Double-tap a step quickly | One request | heuristic | no | Pass |
| B20 | demo | Sign in with Play-review demo login | Demo job; no calls to the server | design spec | no | Pass |
| B21 | D1 | Loading date / info tiles | Date matches web (20 Dec 2026) | web job view | no | Pass |

## U. Unit (pure functions, mocks only)

| ID | Function | Scenario | Expected | Source | Status |
|---|---|---|---|---|---|
| U1 | app `buildTripFlow` vs server `driverSteps` | counts (0,0) (1,0) (0,2) (2,2) (3,1) | Same step ids in same order | driverStep lock must match app | Pass |
| U2 | app `nextDriverStep` | status `in_transit`, `PENDING`, `null`-ish | Same as web (index −1 ⇒ started) | web stepper | Pass |
| U3 | server `checkDriverStep` | requested == current | Clear outcome (see A25) | heuristic | Fail (same as A25) |
| U4 | app offloading damage mapping | qty blank + amount set | not silently dropped (see B6) | heuristic | Fail (same as B6) |

## Added during run

| ID | Record | Steps | Expected | Source | Writes | Status |
|---|---|---|---|---|---|---|
| A26 | client 1 | `PATCH /api/clients/<id>/password` with **no token**, id taken from a driver's /trips reply | 401/403 | heuristic (account security) | yes | Fail |
| A27 | D11 | Start T11B while T11A is still `loading` | 409: one running job per driver/truck | user rule: one truck + one driver = one job | yes | Fail |
| B22 | D13 | Open the app while the server is unreachable | Job (or a clear offline message); stay signed in | heuristic | no | Fail |
| B23 | D13 | Open the app while the server answers 503 (as during a deploy) | Stay signed in, retry | heuristic | no | Fail |
| B24 | D6 | Open the app as D6 (T06A completed, T06B queued) | T06B shown, T06A hidden | web: completed jobs leave the driver queue | no | Pass |
| S1 | build | Size of app-release.aab | Small download | user: "very lightweight" | no | Pass: 50.7 MB bundle, of which 27 MB debug symbols kept by Play; ~9-10 MB per phone |

## Run 2 — fix re-test

Every bug's case was re-run after the fixes, on a fresh seed. Results and evidence: TESTING.md → Run 2.

| Cases | Result |
|---|---|
| A2–A7, A11–A20, A24–A27 (server bugs 001–012, 015, 016, 018, 021, 022, 024–026) | Pass (fix_check.py, 23 checks) |
| Regressions: admin, client, first-login password change, single/multi-stop flows, queue, legacy status | Pass (10 checks) |
| B6, B15, B16, B22, B23, B3 confirm text (app bugs 013, 014, 017, 019, 020, 027) | Pass (browser) |
| 023 weight unit | Fixed on the web (string check) |

## Run 3 — re-test of 028–034

| Case | Record | Expected | Status |
|---|---|---|---|
| 028 | client 1 / client 2 bookings | own 200, other 403, admin 200 | Pass |
| 029 | server start with empty `JWT_SECRET` | refuses to start | Pass |
| 030 | forgot-password log | no code in the log | Pass (code read) |
| 031 | client 1 login | 5×401 then 429; client 2 unaffected | Pass |
| 032 | new driver registered by admin | asked for own password; change rules; old password refused | Pass (API + app) |
| 033 | upload folder `../secrets` | 400 | Pass |
| 034 | backend git index | node_modules untracked | Pass (staged) |
| R | all Run 2 checks | unchanged | Pass (33/33) |

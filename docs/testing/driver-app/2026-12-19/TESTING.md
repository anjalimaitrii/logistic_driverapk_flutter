# Driver app — test results (2026-12-19)

Cases and their statuses: [TEST-CASES.md](TEST-CASES.md).
Nothing was fixed during testing. Each fix waits for approval, bug by bug.

## 1. Environment

| Item | Value |
|---|---|
| Machine | This PC. i7-3540M (3rd gen, below the minimum: WARN), 15.9 GB RAM, Node 22.21.1 |
| Database | Docker failed (WSL would not start). User chose native `mongod.exe` 8.2 on `127.0.0.1:27018` with a throwaway data folder. The user's own MongoDB service was not touched. |
| Backend | `logistic-backend` working tree (with the uncommitted driver-app changes), `node --import tsx src/server.ts` on `127.0.0.1:5055`. Every `.env` key was overridden from a scratch `test.env`: local DB, dummy AWS/SES keys, Trakzee pointed at a dead port, test admin logins. Checked that no `.env` value reached the process. |
| App | Flutter 1.0.3+5, web build in **profile** mode (`--dart-define=API_URL=http://127.0.0.1:5055/api`), served on `127.0.0.1:8099` and driven in the built-in browser at 375×812 (phone size) |
| Modes | Unit + Browser, no agents (agent mode not allowed: CPU below minimum) |
| Data | `seed.mts` creates drivers D1–D13 (one per scenario), two clients and booking T99 owned by the second client. Re-running the seed resets the DB. |

Scratch files (not in any repo): `C:\Users\pc\AppData\Local\Temp\claude\s\508583967147\scratchpad\drvtest\` — `seed.mts`, `api_cases.py`, `peek.py`, `adv.py`, `fake_server.py`, `evidence\api-results.json`, logs.

## 2. Results

| Type | Cases | Pass | Fail | Blocked |
|---|---|---|---|---|
| API (A1–A27) | 27 | 7 | 20 | 0 |
| Browser (B1–B24) | 24 | 18 | 5 | 1 (B7) |
| Unit (U1–U4) | 4 | 2 | 2 | 0 |
| Build size (S1) | 1 | 1 | 0 | 0 |
| **Total** | **56** (50 approved + 6 added during run) | 28 | 27 | 1 |

Before the run: `flutter analyze` clean, `flutter test` 33/33, backend `npm test` 245/245, `flutter build appbundle --release` OK.

### What could not be tested

- **Photos and the document scanner (B7):** the web build cannot drive the phone camera or the OS file picker, and the scanner plugin works only on Android/iOS. Upload *failure* was confirmed at the API (dummy S3 key gives 500). The rule that the app does not save the receipt when an upload fails was checked by reading the code only.
- **Successful S3 upload:** dummy keys by choice. No real bucket was used.
- **Android-only behaviour:** back button, location permission prompt, GPS on a real phone, app killed in the background. These need a phone or emulator running the release build.
- **Trakzee live GPS on Trip Start:** pointed to a dead port, so the server used the phone position fallback.

## 3. Bugs

Severity: **Critical** = data loss, account takeover or anyone can change money/records. **High** = breaks the one-job trip flow or logs drivers out. **Medium** = wrong data or a confusing dead end. **Low** = wording, polish.

| ID | Severity | Where | Bug | Case | Evidence |
|---|---|---|---|---|---|
| SPD-DRV-001 | Critical | backend `PATCH /api/clients/:id/password` | No login needed: anyone can set any client's password, then log in as that client. The client id is sent to every driver in `/trips`. | A26 | 200 without a token; client login with the new password then 200 |
| SPD-DRV-002 | Critical | backend `DELETE /api/bookings/:id` (`cancelBooking`) | A driver token can delete any booking, including another client's. Only `role === "client"` is checked. | A14 | T99 DELETE 200; admin GET afterwards 404 |
| SPD-DRV-003 | Critical | backend `POST /driver-app/login` | NoSQL injection: `{"email":{"$ne":null}}` plus the shared default driver password logs in as the first driver. | A3 | 200 + token for D1 |
| SPD-DRV-004 | Critical | backend `/api/routes`, `/api/goods-types`, `/api/locations` | A driver token can create, edit and delete rate routes (allocation money set to 999999), goods types and locations. | A17–A19 | 201/200/200 |
| SPD-DRV-005 | Critical | backend `/api/bookings` | A driver token can read any booking with its money fields, and create a booking for any client. | A15, A16 | GET 200 (finalAmount 48500); POST 201 TRIP-001 |
| SPD-DRV-006 | Critical | backend `src/loadEnv.ts` (found by reading code) | Real database connection string and admin passwords are written into source as dev defaults, and the file is in git (commit 46596da). Values not repeated here. | — | code read |
| SPD-DRV-007 | High | backend driver status update | A driver can start a second job while the first is still running, so one truck/driver ends up with two active trips. Breaks the "one truck + one driver = one job" rule. | A27 | T11A `loading` + T11B `started`, both active |
| SPD-DRV-008 | High | backend driver login + status update | A Suspended driver can still log in and move trips. | A5 | login 200, PATCH started 200 |
| SPD-DRV-009 | High | backend driver status update | Two identical step requests at the same moment both succeed: two "Started" entries in the timeline (read, then an unconditional update). | A11 | both 200; timeline Started ×2 |
| SPD-DRV-010 | High | backend driver status update | A booking still at Settlement Pending is hidden from the driver's list, but the server accepts status changes for it. | A7 | PATCH started 200 on T03 |
| SPD-DRV-011 | High | backend `GET /driver-app/trips` | The reply carries finance fields (finalAmount, advancePaid, zraInvoiceNo), the full timeline, and the client's email, id and mustChangePassword flag. A driver needs none of these. | A6 | api-results.json |
| SPD-DRV-012 | High | backend login | No limit on wrong passwords: 30 bad tries, then the right one still works. Worse because all drivers share one default password. | A20 | 30 × 401, then 200 |
| SPD-DRV-013 | High | app start (`checkSavedAuth`) | If the server answers anything other than 200 at app start (500/502/503 during a deploy or outage), the app deletes the saved login. Every driver who opens the app at that moment is logged out. | B23 | fake 503 server; token gone from storage; login screen |
| SPD-DRV-014 | High | app `api_service` | No request timeout. On a network that stalls, the step button spins forever and the driver cannot retry; refresh calls pile up every 30 s. | B15 | fake server that never answers; spinner still on after 90 s+ |
| SPD-DRV-015 | Medium | backend login | Email match is case-sensitive: `D1.Single@…` gives "Driver not found". | A2 | 404 |
| SPD-DRV-016 | Medium | backend driver status update | POD, damages and attachments are accepted on any step, not only the final Offloaded. A request with `deliveryOrders: []` wipes the POD that ops entered on the web. | A13 | POD gone after PATCH `arrived` |
| SPD-DRV-017 | Medium | app receipt (`offloading_sheet.dart`) | A damage row with an amount but no quantity is dropped without warning. | B6, U4 | amount 700, blank quantity → `damages: []` |
| SPD-DRV-018 | Medium | backend driver status update | A non-numeric damage amount crashes the request with 500 "Cast to embedded failed" instead of a 400 message. | A12 | 500 |
| SPD-DRV-019 | Medium | app start | Opening the app with no network shows the login screen instead of the job or an offline message. The token is kept, so it recovers on the next start with signal. | B22 | backend stopped; login screen; token still stored |
| SPD-DRV-020 | Medium | app (401 handling) | When the server rejects the token, the app shows the server's "Session expired or invalid. Please log in again." but stays on the stale job screen; auto-refresh fails silently and every button keeps failing. | B16 | backend restarted with a new signing secret |
| SPD-DRV-021 | Medium | backend `/driver-app/trips` | A deleted driver's token still gets their trips for up to 30 days (`/me` already gives 404). | A24 | /trips 200 after delete |
| SPD-DRV-022 | Low | backend + app message | Repeating a step that already saved (e.g. response lost on a bad network) gives 409 `Trip is at "reached"`: an error for a step that worked, with the raw status id. The same raw id shows in B13. | A25, U3, B13 | 409 |
| SPD-DRV-023 | Low | app vs web | Weight unit: app shows "30 kg"; web job view shows "Tons"; other web pages show "kg". Which is correct? | B2 | screen |
| SPD-DRV-024 | Low | backend login | Login says whether an email exists: 404 "Driver not found" vs 401 "Invalid credentials". | A4 | 404 vs 401 |
| SPD-DRV-025 | Low | backend upload | Failed upload returns the raw AWS error text in `detail`. | B7 (API) | 500 with AWS message |
| SPD-DRV-026 | Low | backend `/driver-app/trips` | With two active jobs, which one the app shows depends on database order; the list is not sorted. | A21, B17 | T11A shown, order not guaranteed |
| SPD-DRV-027 | Low | app confirm dialog | Trip Start confirm reads `Mark this trip as "Trip Start"?` with no city; every other step says "at Lusaka". | B3 | screen |

**Totals:** 6 Critical, 8 High, 7 Medium, 6 Low = 27 bugs (26 reproduced, 1 found by reading code).

### Passed and worth knowing

- Single-stop and multi-stop flows (B4, B8): labels, order and timeline match the web; the receipt opens only at the last drop.
- POD required, receipt saves POD and damages; "Trip offloaded" card until ops act (B5, B9, B10).
- Ops changes the trip on the web while the driver's screen is old: clear error, then the screen refreshes (B13).
- Server down during use: "Could not reach the server…" and the job stays on screen (B14).
- Double tap sends one request (B19). Demo login works with local sample data only (B20).
- App step list = server step list for 0/1/2/3 pickups and drops (U1).
- Bundle size (S1): the 50.7 MB `.aab` holds 27 MB of debug symbols that Play keeps for crash reports; a phone downloads about 9–10 MB (one CPU type's code plus about 1 MB of app code and assets).

## 4. Cleanup

- Stopped the test backend, the fake servers, the static web server and the throwaway mongod (only processes started for this run).
- Deleted the throwaway Mongo data folder and the token file served to the browser.
- The temporary Flutter test file was deleted right after it ran.
- No change to the user's MongoDB service, `.env` files or production.
- The scratch folder keeps the seed, scripts and `api-results.json` as evidence.

## Run 2 — fixes (all 27 approved)

The user approved fixing all 27 bugs. Each fix has a unit test that failed first, then a re-test on the throwaway DB (fresh seed) through the API and the app's web build. Nothing is committed.

### Checks

| Check | Result |
|---|---|
| Backend `npm run typecheck` | clean |
| Backend `npm test` | 291/291 (was 245; +46 new or rewritten) |
| App `flutter analyze` | No issues found |
| App `flutter test` | 40/40 (was 33; +7 new) |
| Server re-test, `fix_check.py` | 33/33: 23 bug checks + 10 regressions (admin, client, single- and multi-stop flows, queue promotion, legacy status). *Corrected in Run 3: first reported as 34/34 (21 + 13), a miscount.* |
| App re-test in browser | 013, 014, 017, 019, 020, 027 all pass (see below) |

### Fix per bug

| ID | Fix | Where | Re-test |
|---|---|---|---|
| 001 | Password change needs the client's own login or an admin's. The web's first-login screen (no token) still works, once, from the same address, within 15 min of logging in with the temporary password. Min 8 characters, as on the web. | backend `clientController.ts`, `lib/firstLoginWindow.ts` | no token → 401; first login → change 200 → second change 401 → new password logs in; driver token → 403 |
| 002, 004, 005 | `/api/bookings`, `goods-types`, `locations`, `routes`, `notifications`, `chat` take admin and client tokens only. `/api/upload` also takes drivers (both app versions upload POD photos there). | backend `routes/index.ts` | driver → 403 on all; admin and client flows unchanged |
| 003 | Email and password must be text. | `driverAppController.ts` | `{"$ne":null}` → 400 |
| 006 | Hard-coded database URL, signing key and admin logins removed from `src/loadEnv.ts`; a dev start without them now prints which keys are missing. **They are still in git history (commit 46596da): rotate them.** | backend `loadEnv.ts` | grep: none left in tracked files |
| 007 | Trip Start is refused while the same driver or truck has another active job still carrying cargo. A previous trip at its last drop or on its way back does not block, so the normal "next job" flow keeps working. | `driverAppController.ts`, `lib/driverStep.ts` | D11: 409 "Finish TRIP-T11A first: it is at "Loading"." |
| 008 | Suspended or Inactive drivers cannot log in (403), and their open sessions are refused (401). | `driverAppController.ts` (`requireActiveDriver`) | D10 → 403, no token |
| 009 | The step is saved only if the trip is still where it was read; the loser of a race gets 200 (same step) or 409. | `driverAppController.ts` | two taps → one "Started" entry |
| 010 | No step changes before the accountant approves the job (same rule as the list). | `driverAppController.ts` | D3 → 403 "waiting for approval" |
| 011 | The trip list sends only trip id, status, stops, cargo, last point and client name + phone. No money, invoice numbers, timeline, client id or email. | `driverAppController.ts` | keys checked |
| 012 | 5 wrong passwords for one email lock it for 15 min (429 + Retry-After). Per email only: behind the hosting proxy all phones share one address. | `lib/loginThrottle.ts` | 5×401 then 429 |
| 013, 019 | The app signs out at start-up only when the server rejects the login (401/403/404). No signal, timeouts or 5xx keep the driver signed in: the job screen opens from the saved profile with "Can't reach the server — pull down to try again", or a TRY AGAIN screen if no profile is saved yet. | app `auth_state.dart`, `api_service.dart`, `home_screen.dart`, `main.dart` | 503 and server-down starts: still signed in, card shown, TRY AGAIN loads the job when the server is back |
| 014 | Every request times out (20 s; photo uploads 90 s). A refresh already in flight is shared, so slow networks don't pile up requests. | app `api_service.dart`, `auth_state.dart` | stalled server: after ~20 s "Could not reach the server…", button usable again |
| 015 | Email matched without letter case. | `driverAppController.ts` | `D1.Single@Example.Test` → 200 |
| 016 | POD, damages and documents are accepted only with the last drop, and are added to what ops entered (never replaced). | `driverAppController.ts`, `lib/driverReceipt.ts` | ops POD kept; last drop adds POD without duplicates; first drop of a multi-drop trip saves no receipt |
| 017 | The receipt refuses a damage amount with no quantity, or an amount that is not a number, with a message, instead of dropping it. The server checks the same. | app `offloading_sheet.dart`; `lib/driverReceipt.ts` | message shown, nothing sent; with quantity → saved (3 bags / 700) |
| 018 | Bad damage amounts are a 400 with a reason, not a 500. | `lib/driverReceipt.ts` | "abc" → 400, trip unchanged |
| 020 | Any 401 signs the app out and shows the server's reason on the login screen. | app `auth_state.dart`, `login_screen.dart` | rotated key: next refresh → login screen "Session expired or invalid. Please log in again." |
| 021 | Deleted drivers' tokens are refused on every driver-app route (401). | `requireActiveDriver` | /me and /trips → 401 |
| 022 | Repeating the step the trip is already at returns 200 without a second write. Refusals name the step like the web ("Reached Pickup", "B · Load"). | `lib/driverStep.ts` | retry → 200, timeline unchanged; 409 says "Reached Pickup" |
| 023 | The web stores weight in kg (every form says "Weight (kg)"); the app was right. The web job view and the booking review line said "Tons": both now say "kg". | web `jobs/[id]/page.tsx`, `CreateBookingDrawer.tsx` | string check |
| 024 | One answer for unknown email and wrong password: 401 "Invalid email or password." | `driverAppController.ts` | same status and message |
| 025 | Upload failures return a plain message; the provider's error stays in the server log. | `uploadController.ts` | 500 without `detail` |
| 026 | The trip list is ordered: the job being driven, then the next job, then trips whose cargo is off. | `driverAppController.ts` | D11: [T11A, T11B] |
| 027 | Trip Start asks "Start the trip to Lusaka?" (first pickup, as on its button). | app `trip.dart`, `home_screen.dart` | dialog checked |

Also removed from the app: the unused freight amount, advance and balance fields (the server no longer sends them).

### Found while fixing (fixed in Run 3)

| ID | Severity | Where | Finding |
|---|---|---|---|
| SPD-DRV-028 | High | backend `getBookingById` | A **client** can read any other client's booking by id (no owner check); only drivers are blocked now. |
| SPD-DRV-029 | High | backend `auth.ts`, controllers | If `JWT_SECRET` is ever missing, tokens are signed and checked with the public string `fallback_secret`. |
| SPD-DRV-030 | Medium | backend `forgotPassword` | The password-reset code is written to the server log in plain text. |
| SPD-DRV-031 | Medium | backend `/api/clients/login` | Client login has no lock-out (only driver login got one). |
| SPD-DRV-032 | Medium | backend driver accounts | All drivers start on one shared default password. The lock-out stops guessing one driver, not trying that password across many emails; a forced first-login change, as clients have, would close it. |
| SPD-DRV-033 | Low | backend upload | The `folder` field is taken from the request, so a caller picks any folder in the bucket. |
| SPD-DRV-034 | Low | backend repo | `node_modules` is committed. |

### Deploy notes

- Deploy the backend before (or with) the new app build. The live 1.0.2 app keeps working: it only checks for 200 on a step, ignores the removed money fields, and its bare-URL attachments and started → loading skip are still accepted.
- The web needs no change for the client first-login flow. The two weight labels are a web change.
- Rotate the credentials that were in `src/loadEnv.ts` (database user password, the two admin passwords, the dev signing key). They stay readable in git history.

## Run 3 — fixes for 028–034

The user approved fixing 028–034. For 032 the user chose: drivers set their own password at first login, with no reset button (a driver who forgets it needs a developer to reset it in the database). Nothing is committed.

### Checks

| Check | Result |
|---|---|
| Backend `npm run typecheck` | clean |
| Backend `npm test` | 305/305 (14 more than Run 2) |
| App `flutter analyze` | No issues found |
| App `flutter test` | 44/44 (4 more) |
| New fixes, `fix_check2.py` (fresh seed) | 6/6 |
| Earlier fixes again, `fix_check.py` (fresh seed) | 33/33 |
| Server start without `JWT_SECRET` | refuses: "JWT_SECRET is not set. Refusing to start." exit 1 |
| App, new password screen (browser) | mismatch, wrong current password and success all as expected |

### Fix per finding

| ID | Fix | Where | Re-test |
|---|---|---|---|
| 028 | A client opens a single booking (and its documents) only if it is theirs or their company's — the same rule as the bookings list. | backend `bookingController.ts` (`canSeeBooking`) | own 200; other client's 403 (booking and documents); admin 200 |
| 029 | No built-in signing key anywhere. Tokens are signed and checked only with `JWT_SECRET`, and the server refuses to start without it. | backend `lib/jwtSecret.ts`, `auth.ts`, `clientController.ts`, `driverAppController.ts`, `server.ts` | a token signed with the old public string is refused; start without the key exits |
| 030 | The reset code is no longer written to the server log. | backend `clientController.ts` | code read: the log line now says only "reset code sent" (with dummy email keys the send fails before that line, so it can't be shown live) |
| 031 | Client login: 5 wrong passwords for one email/phone lock it for 15 min (429); text-only fields. Keyed by what was typed, not the address (all browsers share the proxy's address). | backend `clientController.ts` | 5×401 → 429 even with the right password; another client unaffected |
| 032 | A driver registered by ops gets `mustChangePassword`; logging in with the shared starting password sets it too (covers drivers registered before). The new app then shows "Set your password" before the job; the server's new `POST /api/driver-app/password` needs the current password, refuses the starting one, refuses fewer than 8 characters. | backend `driverPassword.ts`, `Driver.ts`, `driverController.ts`, `driverAppController.ts`, `driverAppRoutes.ts`; app `change_password_screen.dart`, `auth_state.dart`, `driver.dart`, `main.dart`, `login_screen.dart` (shared styles) | registered driver asked at login and on reopen (`/me`); wrong current 403 (stays signed in); starting password refused as new; after change the new one works and the starting one is refused (401) |
| 033 | Uploads go only to `job-attachments` (the only folder the web and both apps use); any other folder is a 400. | backend `lib/uploadFolder.ts`, `uploadController.ts` | `../secrets` → 400; `job-attachments` and no folder pass |
| 034 | `node_modules` removed from git tracking (`git rm --cached`; staged, not committed; nothing deleted on disk; `.gitignore` already lists it). | backend git index | 2,960 files staged for removal from the repo |

### Limits

- **032:** the live 1.0.2 app has no password screen. Drivers using it keep the shared starting password until they install the new build. Anyone who knows the shared password can still sign in to an account that has not changed it yet; only unique starting passwords would close that.
- **032:** no reset button, by the user's choice. A driver who forgets their password needs a developer to set `mustChangePassword: true` and the starting password again in the database.
- **034:** after this is committed, every server must run `npm install` (or `npm run build`, which includes it) after pulling, because `git pull` removes the old tracked copies. The tracked copy was already incomplete (no AWS SDK, multer, socket.io), so working deploys already do this.
- **029:** every environment (local `.env`, the server) must set `JWT_SECRET`, or the backend will not start.

## Run 4 — next job, repositioning and empty legs (2026-12-21)

User-reported bugs 1–4 (design: `docs/superpowers/specs/2026-12-21-next-job-and-empty-legs-design.md`). Point 5 (a trip on return closing at assignment when the new pickup is its last drop) skipped by the user's choice. Nothing committed.

| Check | Result |
|---|---|
| Backend typecheck / `npm test` | clean / 318/318 |
| App analyze / `flutter test` | clean / 47/47 |
| End to end, `fix_check3.py` (admin + driver APIs, fresh seed) | 8/8 |
| Regression `fix_check.py` / `fix_check2.py` | 33/33 / 6/6 |
| App in browser (D4, offloaded in Chipata, next job from Serenje) | Repositioning card, route with "Empty · Transit Chipata → Serenje", Next Job card; "Reached Serenje — Start TRIP-001" starts it, old trip closes |

| Case | Before | After |
|---|---|---|
| Ops assigns a job to an offloaded / returning driver | app at once showed "New job assigned" (or went blank) | no change until the accountant approves the new job (A1, B1) |
| Accountant approves it | nothing; job queued and invisible | current trip shows Repositioning → next pickup, its empty leg in the route, and the Next Job card (A3, B2) |
| Empty leg billed to the old trip / to the new trip | never in the app | after the old trip's drop / before the new trip's pickup (A3, B2) |
| Driver starts the next job | not possible; ops started it on the web | one button; old diverted trip closes, new job active (A4, B3) |
| Job assigned mid-trip | — | hidden and refused until the current trip's last drop is done (C1) |

**Run 4 addendum — trip started from the warehouse (user report, TRIP-027):** the app now follows the web's rule for Trip Start — the dispatch leg's start (warehouse) when the accountant ticked "Trip started from the warehouse", else the first pickup — and shows "Empty · Dispatch <warehouse> → <pickup>" before the pickup. The server sends each empty leg's type (`kind`). Checked: backend 318/318, app 50/50 (analyze clean); browser: Trip Start "Kabwe" (warehouse), confirm "Start the trip from Kabwe?", Reached Pickup "Lusaka", route starts with the dispatch leg.

**Run 4 addendum — new job at the same place the trip ended (user report, TRIP-029):** when the new job's pickup is the current trip's last drop, the web closes that trip at assignment (unchanged — "close on assign"), so the driver app went blank until approval. The trip list now keeps sending that just-closed trip, as it stood (Offloaded / Returning), until the new job is approved; then the new job shows with Trip Start. This also fixes the driver side of bug 5 (return case) without changing the web. Checked: backend 320/320; `fix_check4.py` 6/6 (offloading and returning at the same place, before/after approval, start; a free driver sees nothing extra); regression `fix_check3` 8/8, `fix_check` 33/33, `fix_check2` 6/6.

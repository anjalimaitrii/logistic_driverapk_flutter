# Driver App Refurbish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Play Store driver app shows the driver only their own job, lets them tap the six trip steps exactly as the web job view does, takes the offloading receipt at the last drop, and the backend refuses anything else from a driver.

**Architecture:** Backend gets one pure rule (`checkDriverStep`) that the driver PATCH runs before any write, plus two read-side fixes (no password hashes, file types for previews). The Flutter app keeps its structure (AuthState + ApiService + models) but folds the detail screen into one job screen, mirrors the web stepper and theme, and moves the offloading submit into AuthState so the demo session never touches the server.

**Tech Stack:** Express 5 + Mongoose 9 + TypeScript (tests: `node:test` via `npm test`), Flutter 3.44 / Dart 3.12 (`flutter test`, `flutter analyze`), `cunning_document_scanner` 3.1.0, `image_picker`, `google_fonts`.

**Spec:** `docs/superpowers/specs/2026-12-19-driver-app-refurbish-design.md` (approved 2026-12-19).

## Global Constraints

- Web admin panel is the reference for every rule: step ids, order, `_n` suffix (only when pickups > 1 or drops > 1), "last drop" rule, labels, button states.
- Step ids: `started`; per pickup `arrived`, `loading`, `departed`; per drop `reached`, `offloading`; final leg `returning`/`repositioning` (never tappable); no `completed`.
- Labels — single stop: `Trip Start`, `Reached Pickup`, `Loading`, `Departed`, `Reached`, `Offloaded`. Multi-stop: `A · Arrived`, `A · Load`, `A · Depart`, `C · Reached`, `C · Offloaded`; letters A, B, C… across pickups then drops.
- A booking with no pickup/drop rows counts as one of each (web uses `[{}]`).
- Driver may never set `returning`, `repositioning`, `completed`.
- Old build 1.0.2+4 (no `arrived` step) must keep working for normal steps: one `arrived`/`arrived_n` may be skipped.
- POD required in the app only; optional on the server.
- Upload: field `files`, form field `folder=job-attachments`, ≤ 10 files per request, 10 MB each.
- Demo login: `review.driver@speedogistic.demo` / `PlayReview#2026`, local only, no network.
- App id `com.maitriiinfotech.speedogistic`; version `1.0.3+5`; minSdk ≥ 24 (Flutter 3.44 default is 24).
- Theme: primary `#D41727`, primary-light `#FCEAEC`, indigo `#6366F1`/`#4F46E5`, emerald `#10B981`/`#ECFDF5`/`#059669`, orange `#F97316`, slate `#F8FAFC #F1F5F9 #E2E8F0 #CBD5E1 #94A3B8 #64748B #0F172A`; Sora headings, DM Sans body; cards radius 20–24, shadow `0 10 30 rgba(15,23,42,.08)`.
- Web panel: no code change. Nothing is committed unless the user asks (user rule); tasks end in a green checkpoint instead of a commit.

## Review Focus

1. **Old build skips `arrived`** — `started → loading` and `departed_1 → loading_2` must be accepted; `returning`/`completed` from the old build must be refused, not crash. (Task 2 tests.)
2. **Ops moved the trip on the web first** — app taps a stale step → server 409 → app refreshes and shows the server's message, never a blank failure. (Task 2 tests 409; Task 6 `serverMessage` test.)
3. **Legacy/odd stored status** (`""`, `pending`, `"Loading "`, unknown) — treated like the web: unknown/blank = before Trip Start; case and padding ignored. (Task 2 + Task 5 tests.)
4. **Booking with no stop rows** — server and app both count 1 pickup + 1 drop; ids unsuffixed. (Task 2 + Task 5 tests.)
5. **Receipt upload fails half-way** (e.g. batch 2 of 2) — no PATCH is sent, sheet stays open with the error, retry works. (Task 6 test on `chunk` + code path in `submitOffloading`.)

---

## Backend (`C:\Users\pc\Desktop\Maitrii-Infotech\logistic-backend`)

### Task 1: Baseline the pending driver-app work

**Files:** none changed — verifies the uncommitted work the spec depends on (`driverAppController.ts`, `settlementController.ts`, `tripContinuity.ts`, `queueActivation.ts` + test).

- [ ] **Step 1:** Run `npm test` → Expected: all tests pass (0 fail).
- [ ] **Step 2:** Run `npm run typecheck` → Expected: exit 0, no errors.
- [ ] **Checkpoint:** if either fails, stop and fix before Task 2 (that work ships with this release).

### Task 2: Pure driver step rule

**Files:**
- Create: `src/lib/driverStep.ts`
- Test: `test/driverStep.test.ts`

**Interfaces:**
- Produces: `driverSteps(pickupCount: number, dropoffCount: number): string[]` and
  `checkDriverStep(current: string | undefined, requested: string | undefined, pickupCount: number, dropoffCount: number): { ok: true; step: string } | { ok: false; status: 400 | 409; message: string }`

- [ ] **Step 1: Write the failing tests** (`test/driverStep.test.ts`, node:test + assert/strict):
  - `driverSteps(1,1)` deep-equals `["started","arrived","loading","departed","reached","offloading"]`.
  - `driverSteps(2,1)` deep-equals `["started","arrived_1","loading_1","departed_1","arrived_2","loading_2","departed_2","reached_1","offloading_1"]`.
  - `driverSteps(0,0)` equals `driverSteps(1,1)`.
  - single stop forward: `("", "started")`, `("pending","started")`, `("started","arrived")`, `("arrived","loading")`, `("departed","reached")`, `("reached","offloading")` → `ok: true` with `step` = requested.
  - old build skip: `("started","loading",1,1)` ok; `("departed_1","loading_2",2,2)` ok; `("started","departed",1,1)` → 409.
  - case/padding: `(" Loading ","DEPARTED",1,1)` ok with `step: "departed"`.
  - back/repeat: `("loading","started")` → 409; `("loading","loading")` → 409; message contains `loading`.
  - jump: `("started","reached",1,1)` → 409.
  - not a driver step → 400: `returning`, `repositioning`, `completed`, `offloading_1` on a 1×1 trip, `""`, `undefined`.
  - fleet-owned: current `returning` / `repositioning` / `completed` + any driver step → 409, message `"This trip is with the fleet team now."`.
  - unknown current (`"in_transit"`) behaves like blank: `started` ok, `loading` → 409.
- [ ] **Step 2:** `npm test` → Expected: FAIL, cannot find module `driverStep.js`.
- [ ] **Step 3: Implement** in `src/lib/driverStep.ts`. Counts floor at 1; `multi = p > 1 || d > 1`; normalise with trim + lowercase. Order of checks: requested not in list → 400 `"This step can't be set from the driver app."`; current in `["returning","repositioning","completed"]` → 409 fleet message; `curIdx` = index of current or -1; ok when `reqIdx === curIdx + 1`, or `reqIdx === curIdx + 2` and `steps[curIdx + 1]` matches `/^arrived(_\d+)?$/`; else 409 `` `Trip is at "${current || "not started"}". Refresh and try again.` ``.
- [ ] **Step 4:** `npm test` → Expected: PASS.

### Task 3: Lock the driver PATCH and stop leaking hashes

**Files:**
- Modify: `src/controllers/driverAppController.ts` (`getDriverMe`, `getDriverTrips` populate, `updateDriverTripStatus`)
- Test: `test/driverAppGuard.test.ts`

**Interfaces:**
- Consumes: `checkDriverStep` (Task 2), `driverStatusFor` from `src/lib/tripStatus.ts`.

- [ ] **Step 1: Write the failing tests** — call the exported `updateDriverTripStatus(req, res, next)` with a fake `res` (`status()` records code, `json()` records body) and `node:test` `mock.method` on the Mongoose models:
  - `req.user.role = "admin"` → 403; `Booking.findByIdAndUpdate` not called.
  - driver, `Assignment.findOne` → null → 403 `"This job is not assigned to you."`; no write.
  - driver, assignment found, `Booking.findById` → `{tripStatus:"started", pickupLocations:[{}], dropoffLocations:[{}]}`, body `{tripStatus:"returning"}` → 400; no write.
  - same booking, body `{tripStatus:"reached"}` → 409; no write.
  - booking not found → 404.
- [ ] **Step 2:** `npm test` → Expected: the guard tests FAIL (handler currently writes).
- [ ] **Step 3: Implement.** In `updateDriverTripStatus`, before any write: role check (403 `"Only drivers can update trips here."`); `Assignment.findOne({ bookingId, driverId: req.user.id, queueStatus: "active" })` else 403; load booking `tripStatus pickupLocations dropoffLocations` (404 if missing); `checkDriverStep(...)`, on `!ok` respond with its status + message. Use `check.step` (normalised) for the write and timeline. Replace the hand-written offloading + final-leg driver-status blocks with one `driverStatusFor(step, p, d)` block (same rule as ops `updateBookingStatus`). Delete the now-unreachable `completed` branches (end coords, promotion, filing) and the `"completed"` 403 pre-check (Task 2 rule refuses it with 400). Keep `started` → Trakzee/phone coords + `onTripStarted`; keep `normalizeAttachments`.
  Also: `getDriverMe` → `.select("-password")`; `getDriverTrips` populate `{ path: "clientId", select: "-password" }`.
- [ ] **Step 4:** `npm test` and `npm run typecheck` → Expected: PASS, exit 0.

### Task 4: File types for POD previews

**Files:**
- Modify: `src/lib/fileLinks.ts` (add export), `src/controllers/bookingController.ts` (`getBookingAttachments`)
- Test: `test/fileLinks.test.ts` (append)

**Interfaces:**
- Produces: `fileTypeFor(stored: string | undefined, name: string, url: string): string`

- [ ] **Step 1: Write the failing tests:** `fileTypeFor("", "a.JPG", "")` → `"image/jpeg"`; `("application/octet-stream", "", "https://b/x/k.png?X-Amz=1")` → `"image/png"`; `.jpeg` → jpeg, `.webp` → `image/webp`, `.pdf` → `application/pdf`; `("image/png","a.pdf","")` → `"image/png"` (real stored type wins); `("", "noext", "")` → `""`.
- [ ] **Step 2:** `npm test` → FAIL (`fileTypeFor` not exported).
- [ ] **Step 3: Implement** — only replace when stored is empty or `application/octet-stream`; extension from name, else from URL path before `?`. In `getBookingAttachments` use `type: fileTypeFor(a.type, a.name || "", a.url)`.
- [ ] **Step 4:** `npm test` + `npm run typecheck` → PASS.

---

## Flutter app (`C:\Users\pc\Desktop\Maitrii-Infotech\logistic_driverapk_flutter`)

### Task 5: Trip model mirrors the web

**Files:**
- Modify: `lib/models/trip.dart`
- Test: `test/trip_flow_test.dart` (create); keep `test/last_offloading_test.dart`; delete `test/widget_test.dart` (default counter test, never valid for this app)

**Interfaces:**
- Produces:
  - `buildTripFlow(Trip)` — unchanged signature; labels now as Global Constraints; `TripStep` gains `city` getter via `location?.city`.
  - `enum TripStage { running, offloaded, returning, repositioning }`
  - `TripStage tripStage(Trip trip)` — `repositioning`/`returning` from status; `offloaded` when `isLastOffloadingStep`; else `running`.
  - `TripStep? nextDriverStep(Trip trip)` — null unless stage is `running`; blank/unknown status → `started`; never a final-leg step.
  - `ClientInfo.fromJson` reads `contact` (backend field) falling back to `phone`.

- [ ] **Step 1: Write the failing tests:** labels for 1×1 = `['Trip Start','Reached Pickup','Loading','Departed','Reached','Offloaded']` (final leg excluded); 2×2 labels include `'A · Arrived','B · Depart','C · Reached','D · Offloaded'`; `nextDriverStep` for status `''`, `'pending'`, `'in_transit'` → `started`; `' Loading '` → `departed`; `'reached'` → `offloading`; last offloading / `returning` / `repositioning` → null; `tripStage` for `'offloading'` (1×1) = offloaded, `'offloading_1'` (1×2) = running; no stop rows → ids unsuffixed; `ClientInfo.fromJson({'name':'X','contact':'097'}).phone == '097'`.
- [ ] **Step 2:** `flutter test test/trip_flow_test.dart` → FAIL.
- [ ] **Step 3: Implement** in `lib/models/trip.dart`.
- [ ] **Step 4:** `flutter test` → PASS (both test files).

### Task 6: Upload + status API

**Files:**
- Modify: `lib/services/api_service.dart`, `lib/services/auth_state.dart`, `pubspec.yaml` (add `http_parser: ^4.1.2`, version `1.0.3+5`)
- Test: `test/api_helpers_test.dart`

**Interfaces:**
- Produces (in `api_service.dart`): `String contentTypeFor(String fileName)`, `List<List<T>> chunk<T>(List<T> items, int size)`, `String serverMessage(String body, String fallback)`.
- Produces (in `AuthState`):
  - `Future<String?> updateTripStatus(String bookingId, String statusId)` — null on success, else message; on 403/409 calls `fetchTrips()` first. Phone GPS only for `started`.
  - `Future<String?> submitOffloading(String bookingId, String statusId, {required List<String> deliveryOrders, required List<Map<String, dynamic>> damages, required List<XFile> files})` — demo: sets status locally, no network; real: upload (batches of 10, content types) then PATCH; any failure → message, no PATCH after a failed upload.
  - Demo creds per Global Constraints; demo trip starts at `''` (before Trip Start); no `licenseNumber`.

- [ ] **Step 1: Write the failing tests:** `contentTypeFor('DOCUMENT_SCAN_1_x.jpg') == 'image/jpeg'`, `.JPEG` → jpeg, `.png` → `image/png`, `.webp` → `image/webp`, `.heic`/no ext → `application/octet-stream`; `chunk([1..23], 10)` lengths `[10,10,3]`, `chunk([], 10)` empty; `serverMessage('{"message":"Trip is at x"}','f') == 'Trip is at x'`, `serverMessage('<html>','f') == 'f'`, `serverMessage('{"error":"File upload failed"}','f') == 'File upload failed'`.
- [ ] **Step 2:** `flutter test test/api_helpers_test.dart` → FAIL.
- [ ] **Step 3: Implement**; `uploadFiles` sends `MultipartFile.fromBytes(..., contentType: MediaType.parse(contentTypeFor(name)))` per batch of 10 and concatenates `files`.
- [ ] **Step 4:** `flutter test` → PASS.

### Task 7: Web theme + one job screen

**Files:**
- Modify: `lib/theme/app_colors.dart` (web palette), `lib/main.dart` (ThemeData: DM Sans text theme, primary red, slate-50 scaffold), `lib/screens/home_screen.dart` (rewrite: top bar with logo + driver + logout; job header card — trip id, client, cargo, loading date; stops card; stepper or status card; empty state; pull-to-refresh), `lib/screens/login_screen.dart` (restyle, same behaviour)
- Create: `lib/theme/app_text.dart` (`AppText.display(...)` Sora, `AppText.body(...)` DM Sans, `AppText.label(...)` uppercase tracked), `lib/widgets/trip_stepper.dart` (`TripStepper`, `TripStatusCard`), `lib/widgets/offloading_sheet.dart` (`showOffloadingSheet(...)`)
- Delete: `lib/screens/job_detail_screen.dart`, `lib/screens/profile_screen.dart`, `lib/services/mock_data.dart`, `test_app/`, `licenseNumber` + `toJson` in `lib/models/driver.dart`

**Interfaces:**
- Consumes: Task 5 (`buildTripFlow`, `nextDriverStep`, `tripStage`, `isLastOffloadingStep`), Task 6 (`updateTripStatus`, `submitOffloading`).
- Produces: `TripStepper({required Trip trip, required bool busy, required ValueChanged<TripStep> onTap})`; `TripStatusCard({required Trip trip})`; `Future<void> showOffloadingSheet(BuildContext, {required Trip trip, required String statusId, required AuthState authState})`.

- [ ] **Step 1:** Stepper layout = web: Trip Start full width; per pickup (multi: `PICKUP A · city` caption) Arrived full width, row Load | Depart; per drop (multi: `DROPOFF C · city`) row Reached | Offloaded. States: done emerald-50/emerald-600 + check + `DONE`; current indigo-600/white + `CURRENT`; next orange-500/white + `TAP TO UPDATE`; later slate-50/slate-300 disabled. Only `nextDriverStep` is tappable.
- [ ] **Step 2:** Tap flow: last drop offloading → `showOffloadingSheet`; else confirm dialog → `updateTripStatus`; error → SnackBar with the message.
- [ ] **Step 3:** Status card replaces the stepper when stage ≠ running: offloaded `Trip offloaded — waiting for the fleet team`; returning `Returning to yard` (+ lastPoint label); repositioning `New job assigned — head to {lastPoint.label}`.
- [ ] **Step 4:** Offloading sheet = web modal: title `Cargo Offloading Receipt`, `POD NUMBERS *` rows (`POD #n`) + `+ Add`, `DAMAGES` rows (`Qty with units (e.g. 2 bags)` + `Amount`) + `+ Add`, `OFFLOADING ATTACHMENTS` thumbnails with remove; buttons Scan document (`scanDocuments(scannerSource: ScannerSource.cameraAndGallery, androidScannerMode: AndroidScannerMode.full, output: ScanOutput.images, noOfPages: 10)`), Photo (camera, quality 70), Gallery (`pickMultiImage(imageQuality: 70)`); `Submit Offloading`; inline errors; blank damage qty rows dropped, amount `double.tryParse` (null when blank, as web).
- [ ] **Step 5:** Delete dead files; `flutter analyze` → Expected: `No issues found!`; `flutter test` → PASS.

### Task 8: Release checks

**Files:** `pubspec.yaml` (version already 1.0.3+5).

- [ ] **Step 1:** `flutter build web` + serve + demo login in the browser pane → screenshots: login, Trip Start next, mid-trip, receipt sheet, status card. Compare with the web job view.
- [ ] **Step 2:** `flutter build appbundle --release` → Expected: `app-release.aab` built, minSdk 24 in merged manifest.
- [ ] **Step 3:** Backend `npm test` + `npm run typecheck` once more; final whole-change review (fresh reviewer).
- [ ] **Hand-off (user):** commit, deploy backend (deploy path still unconfirmed), then upload AAB, update Play Console → App access demo creds.

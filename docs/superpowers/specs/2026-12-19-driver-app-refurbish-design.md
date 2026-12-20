# Driver app refurbish — design

Date: 2026-12-19 · Repos: `logistic_driverapk_flutter` (main), `logistic-backend` (driver-app endpoints + attachment read). Web panel: no code change.

## Intent

The Speedogistic Play Store driver app must follow today's trip logic exactly, with the web admin panel as the reference for every rule. A driver logs in, sees only their own job, taps through the six trip steps, and at the last drop submits the offloading receipt (POD/DO numbers, damages, scanned documents and photos) — the same receipt ops fill in on the web. Nothing else. Keep the app small: no features, screens or code beyond this.

## Goals

1. Driver sees only their own current job (already true: `GET /api/driver-app/trips`).
2. Driver can set, in order: **Trip Start → Reached Pickup → Loading → Departed → Reached → Offloaded**, per stop on multi-stop trips, with the same step ids, order and labels as the web job view page.
3. At the **last** drop, Offloaded opens the offloading receipt: POD/DO numbers (**required in the app**), damages (quantity + amount), attachments. Same fields and payload as the web `OffloadingReceiptModal`.
4. Attachments can be scanned CamScanner-style (auto edge detection, crop, perspective fix, clean-up filters).
5. The server only accepts those six steps from a driver, only for that driver's own active job, only forward.
6. Ship as an update to the existing Play Store app.

## Non-goals

Push notifications, offline queue, trip history, adding POD/scans after the trip is already Offloaded, showing a queued next job, letting the driver start a queued next job (ops do it from the web, as today), navigation/maps, per-driver passwords, profile screen, any web change, a new "remarks" field (Damages is the remarks).

## Anti-goals (failure even if it "works")

- Driver can set Returning, Repositioning or Completed. These stay ops-only (web).
- App step ids, order, suffix rule or "last drop" rule differ from the web/backend.
- Drivers still on the old Play Store build get broken for normal steps after the server change.
- Uploaded images show on the web POD viewer as unreadable files.

## Constraints

- Live Play build is **1.0.2+4**: flow is `started → loading → departed → reached → offloading → returning → completed` (no `arrived`; has Returning/Completed buttons). It keeps calling the same API until drivers update.
- Backend has **uncommitted** driver-app work that this design depends on: `completed` refused from driver app (403), queued-job self-activation in `getDriverTrips`, attachment normaliser (accepts bare URL strings from old builds), `src/lib/queueActivation.ts` + test, settlement-approval activation, `tripContinuity.ts` changes. It must be tested, committed and deployed before the new app ships.
- Flutter **local working copy** (~409 uncommitted lines) already mirrors the web stepper (arrived step, no Completed, final-leg banner, `{name,url,size,type}` attachments, 30-s refresh, scanner). It is the starting point, not the committed version.
- Upload API `POST /api/upload`: field `files`, max **10 files per request**, **10 MB** each, needs auth, returns `{success, files:[{name,url,size,type}]}`. `type` is the multipart part's content type; the web POD viewer previews a file only when `type` starts with `image/`.
- Scanner `cunning_document_scanner` 3.1.0 needs Android minSdk 24 and Google Play services for ML Kit (falls back to a manual-crop scanner without them).
- Prod URL is hard-coded in `lib/services/api_service.dart` (`https://fleet-backend.maitriiinfotech.com/api`); keep it.
- Keep app id `com.maitriiinfotech.speedogistic`; version code must exceed 4.

- Code base to build on (checked 2026-12-19 after `git fetch`): all three repos' main/master match their remotes; nothing newer exists on GitHub. The newest code is the **local working copies** (committed + uncommitted), so that is the base. Backend `dev2` holds one unmerged commit from 2026-09-08 (truck-breakdown CR + payment allocation) unrelated to this work — leave it alone.

## Approaches considered

| Approach | Trade-off | Verdict |
|---|---|---|
| **A. Refurbish on top of the local working copy** | Most web-matching logic already written; only trim, fix and finish. | **Chosen** (user picked "refurbish existing app"). |
| B. Refurbish from the committed (live) version | Throws away done work; re-port arrived step, final-leg handling, attachment shape. | Rejected — redo for nothing. |
| C. Rewrite the app | Most code churn, new bugs, same result. | Rejected — against "no unnecessary code". |

Scanner: keep `cunning_document_scanner` (already a dependency; ML Kit full mode on Android, VisionKit on iOS) rather than add another package or build image processing — it already gives the CamScanner result.

## Design

### 1. Trip steps (app)

Built by `buildTripFlow` in `lib/models/trip.dart`, mirroring the web job view page (`app/(admin)/admin/jobs/[id]/page.tsx`) and `src/lib/tripStatus.ts`:

- Ids: `started`; per pickup `arrived`, `loading`, `departed`; per drop `reached`, `offloading`; then `returning` (or `repositioning` when `lastPoint.source == "reassignment"`) kept in the order but **never tappable**; no `completed` step.
- Suffix rule: `_n` (1-based, per side) on stop steps when pickups > 1 **or** drops > 1.
- Labels = web labels. Single stop: Trip Start, Reached Pickup, Loading, Departed, Reached, Offloaded. Multi-stop: `A · Arrived`, `A · Load`, `A · Depart`, `C · Reached`, `C · Offloaded` — letters run A, B, C… across pickups then drops.
- Only the next step is tappable. Each tap (except last Offloaded) shows a confirm dialog, then `PATCH /api/driver-app/trips/:bookingId/status {tripStatus}`.
- Ops can move the same trip from the web at any time, so the app's copy may be up to 30 s stale. On a 403/409 from the server the app refreshes the trip and shows the server's message instead of a generic failure.
- Trip Start also sends phone GPS as `tripStartCoords` (server prefers the truck's live Trakzee position and falls back to this).
- **After the last Offloaded the stepper is replaced by one status card** (user decision 2026-12-19: "a single entry that shows the trip has been offloaded"). The driver has no buttons from here on; what the card says follows what ops do on the web:
  - last drop offloaded → "Trip offloaded — waiting for the fleet team"
  - ops mark Return (`returning`) → "Returning to yard"
  - ops assign a new job (`repositioning`) → "New job assigned — head to {lastPoint.label}"
  - ops mark Completed → the trip leaves the list; if the next job is now active it appears at Trip Start, otherwise "No active job".
- No receipt after Offloaded: if ops mark the last drop Offloaded on the web first, the POD is entered on the web (user decision 2026-12-19, option A).

### 1b. Screens and theme (match the web panel)

Screens *(builder's call: one job at a time, so no list)*: **Login** → **Job screen** (the home screen: job header with trip id, client, cargo, stops with address and contact, then the stepper or status card). Pull-to-refresh plus the 30-s auto refresh. Logout in the top bar. The separate job-detail screen is folded into the home screen.

Theme = web admin panel (`app/globals.css`, job view page):
- Colours: primary `#D41727` (brand red), primary-light `#FCEAEC`; secondary indigo `#6366F1` / `#4F46E5`; success `#10B981` / light `#ECFDF5`; neutrals slate `#F8FAFC`, `#F1F5F9`, `#E2E8F0`, `#CBD5E1`, `#94A3B8`, `#64748B`, `#0F172A`. Page background slate-50, white cards.
- Fonts: **Sora** for headings, **DM Sans** for body (both via `google_fonts`). Drop Bebas Neue and JetBrains Mono.
- Shape: rounded cards (~20–24 px), soft shadow `0 10px 30px rgba(15,23,42,.08)`, small uppercase letter-spaced labels like the web.
- Step buttons use the web's exact states: done = emerald-50 bg / emerald-600 text + check + "Done"; current = indigo-600 bg / white + "Current"; next = orange-500 bg / white + "Tap to update"; later = slate-50 bg / slate-300 text, disabled.
- Logo: the web's `public/images/logo-hd.svg`, copied into the app's `assets/images/`.

### 2. Offloading receipt (app, last drop only)

Earlier drops on a multi-drop trip get the plain confirm (web does the same).

Bottom sheet "Cargo Offloading Receipt", same fields as web:
- **POD numbers** — one row plus "+ Add"; at least one non-blank required, inline error otherwise.
- **Damages** — rows of "Qty with units (e.g. 2 bags)" + Amount; optional; rows with blank quantity dropped; amount sent as number.
- **Attachments** — thumbnails with remove; buttons:
  - **Scan document** (primary): `CunningDocumentScanner.scanDocuments(scannerSource: ScannerSource.cameraAndGallery, androidScannerMode: AndroidScannerMode.full, output: ScanOutput.images, noOfPages: 10)` → JPEG pages.
  - **Photo**: camera via `image_picker` (`imageQuality: 70`) for cargo/damage pictures.
  - **Gallery**: `pickMultiImage(imageQuality: 70)`.
- **Submit**: upload attachments, then `PATCH …/status` with `{tripStatus: <last offloading id>, deliveryOrders, damages, attachments}` where `attachments` is the `{name,url,size,type}` list the upload returned. If upload fails nothing is patched; error shown inline in the sheet; driver can retry.

### 3. Upload fixes (app, `ApiService.uploadFiles`)

- Set each part's content type from the file extension (`.jpg/.jpeg` → `image/jpeg`, `.png` → `image/png`, else `application/octet-stream`) so the web viewer previews it.
- Send in batches of at most 10 files per request; concatenate results.

### 4. Demo login (Play Store review)

Keep the local-only demo session (sample trip, no backend calls) but change its credentials to `review.driver@speedogistic.demo` / `PlayReview#2026` — not a real person's email, not the shared driver password. Ops update Play Console → App access with these.

### 5. Remove dead code

- `lib/screens/profile_screen.dart` (nothing navigates to it) and `licenseNumber` in `lib/models/driver.dart` if only the profile used it.
- `lib/services/mock_data.dart` (unused).
- `lib/screens/job_detail_screen.dart` once its content is folded into the home/job screen (§1b).
- Bebas Neue / JetBrains Mono usage and the old teal/asphalt palette in `lib/theme/app_colors.dart`, replaced by the web palette.
- `test_app/` folder (leftover scaffold from the first commit).
- Any import/dependency left unused after the above.

### 6. Backend: lock the driver endpoint

In `updateDriverTripStatus` (`src/controllers/driverAppController.ts`), before any write:

1. `req.user.role === "driver"`, else 403.
2. An `Assignment` exists with `{bookingId, driverId: req.user.id, queueStatus: "active"}`, else 403 "This job is not assigned to you."
3. Build the driver step list from the booking's pickup/drop counts (same ids and suffix rule as §1). The requested `tripStatus` must be in that list, else 400 (this also refuses `returning`, `repositioning`, `completed`, and junk).
4. Forward only: the requested step must be the **next** step after the current `tripStatus` (empty/`pending` = before `started`), except that a single `arrived`/`arrived_n` step may be skipped — the live 1.0.2+4 build has no arrived step. Anything else → 409 with the current status in the message. A trip already at `returning`/`repositioning`/`completed` → 409 "This trip is with the fleet team now."
5. POD stays optional on the server (the web/ops path is unchanged; the app enforces it).

Put the rule in a pure function `src/lib/driverStep.ts` (e.g. `checkDriverStep(current, requested, pickupCount, dropoffCount)`) with unit tests in `test/driverStep.test.ts` (runner: `npm test`, node:test + tsx), covering single/multi stop, skip-arrived, back-step, repeat-step, final-leg refusal.

Remove the now-unreachable `completed` branches from `updateDriverTripStatus` (the 403 guard already returns before them).

### 6b. Backend: stop leaking password hashes to phones *(builder's call, from review)*

- `GET /api/driver-app/trips` populates the full `clientId` document, bcrypt `password` included → populate with `select: "-password"`.
- `GET /api/driver-app/me` returns the full Driver document, `password` included → `.select("-password")`.
- Nothing else is trimmed: the live 1.0.2+4 build reads client name/phone, `finalAmount`, `advancePaid`, cargo, stops, `tripId`, `tripStatus`.

### 6c. Backend: previews for driver uploads already stored *(builder's call, from review)*

Old builds upload with no content type (stored `type` is `application/octet-stream` or empty), so the web POD viewer cannot preview them — including every driver POD image already in prod. Fix at read time, no data rewrite: in `getBookingAttachments` (`src/controllers/bookingController.ts`), when the stored `type` is empty or `application/octet-stream`, infer it from the file name/URL extension (`.jpg/.jpeg/.png/.webp/.pdf`). Covers old builds still in use, new uploads and existing records. The app also sets the right content type (§3) so S3 serves the file correctly.

### 7. Release order

1. Backend: run `npm test`, commit pending driver-app work + §6–6c, deploy. **Open:** the GitHub Actions deploy workflows were deleted on 2026-08-27 (commit f1e3b89) and `main` is 13 commits past that — how prod is deployed today, and which commit it runs, is still to be confirmed.
2. App: commit, bump to `1.0.3+5`, confirm minSdk ≥ 24, `flutter build appbundle --release`, upload to Play Console production, update App access demo credentials.

## Left to the builder

Widget structure and styling (keep current palette), exact confirm/error wording, whether Dart unit tests for `buildTripFlow`/`isLastOffloadingStep` are added (recommended, small), commit granularity.

# Driver app: next job, repositioning and empty legs — design (short)

Agreed with the user on 2026-12-21 (bugs 1–4 of their list). Point 5 (a trip on
return closing as soon as a new job is assigned at its last drop) is **skipped for
now** by the user's choice; web behaviour is unchanged.

## Why

One truck + one driver = one job at a time, and that job must always be on the
driver's screen. Today a job given to a busy driver is *queued*; the app shows
and accepts only *active* jobs, so the driver never sees the next job, can't
press Trip Start, and ops start it from the web instead. The empty leg the
accountant attaches (e.g. Kabwe → Serenje) is shown on the web but not in the app.

## Flow

1. **Ops assigns a new job** to a driver whose trip is at its last drop or
   returning: nothing changes in the app. The current trip keeps showing as it
   was (Offloaded / Returning), even though the web already shows Repositioning.
2. **Accountant approves the new job**: the app shows
   - the current trip as **Repositioning → <next pickup> (<TRIP> pickup)**,
   - its route with the empty leg,
   - **Next job: TRIP-024 · Serenje → Chibombo** with a button
     **Reached Serenje — Start TRIP-024**.
3. **Driver presses it**: TRIP-024 is set to Trip Start, exactly as when ops
   start it from the web — the trip that was diverted to this pickup closes and
   TRIP-024 becomes active. The driver then continues with Reached Pickup …
   Offloaded. Returning / Completed stay web-only.
4. **Empty legs in the route**: shown on the trip they belong to — after the
   last drop when it belongs to the earlier trip (or nobody has claimed it yet),
   before the first pickup when the accountant gave it to the next trip. Labels
   as on the web (Empty · Dispatch / Transit / Return); no money.

The next job is shown only when: it is the driver's first queued job, the
accountant has approved it, and the current trip's cargo is off (or there is no
current trip). A job assigned mid-trip appears once that trip's last drop is
done; if that trip was never diverted, it stays open for ops to close on the
web — as today when ops start the next trip from the web.

## Approaches

- **Chosen — server sends the next job; app decides the screen.** `/driver-app/trips`
  keeps `data` (active trips) and adds `nextJob` + `emptyLegs` per trip; the
  status endpoint accepts Trip Start on that one queued job. Old app builds
  ignore the new fields.
- Rejected — activate the queued job at approval time: would put two active
  jobs on one truck and change web behaviour.
- Rejected — app-only change: the server refuses steps on queued jobs and
  doesn't send empty legs.

## Not changing

Web panel, billing, accountant page, assignment rules, and point 5.

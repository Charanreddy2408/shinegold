# What the app needs from the backend next

The screens for everything below are finished in the Flutter app (branch `redesign/v2`). The app already sends these requests and reads these answers, so names, types and status codes must match.

The rules in `backend/docs/FARMER_APP_API.md`, section 2, hold here too: paths start with `/api/v1`, money is whole paise, days are `2027-01-01`, moments are ISO 8601 with a time zone, lists are `PaginatedResponse`, errors are `{ "detail": "..." }`.

Nothing here breaks a phone that has not been updated.

## In what order

| Order | Section | Until it is live |
|---|---|---|
| 1 | [Farmer sign-in with a password](#1-farmer-sign-in) | A 10-digit number with a 6-digit password still works, because the app also sends the old fields. A farmer ID, or any longer password, does not |
| 2 | [Procurement](#2-procurement) | The page says "Procurement is not switched on yet" |
| 3 | [App settings and closing for work](#3-app-settings-and-closing-for-work) | The app never asks for an update and has no maintenance page |
| 4 | [Orders and payments for staff](#4-orders-and-payments-for-staff) | The pages work with today's routes. The parts below stay hidden |
| 5 | [Smaller things](#5-smaller-things) | Written with each one |

---

## 1. Farmer sign-in

A farmer signs in with a mobile number **or** a farmer ID, and a password. No code is sent, so there is no SMS cost.

### 1.1 The farmer ID

Give every `farmer_accounts` row a `farmer_code`: `SG` and six digits, such as `SG104233`. Unique, never used again, never changed.

- Pick the digits at random. Counting up would show how many farmers there are, and let somebody try them one after another.
- Fill it for existing accounts in the migration.
- The app accepts `SG` with 4 to 8 digits in any spelling (`sg-104 233`) and sends it as `SG104233`.

### 1.2 `POST /auth/login/farmer` (changed)

```json
{
  "login": "9848012345",
  "password": "482913",
  "mobile_number": "9848012345",
  "pin": "482913"
}
```

| Field | Type | Notes |
|---|---|---|
| `login` | text, required | 10 digits, or `SG` and digits |
| `password` | text, required | 6 to 64 characters, spaces inside allowed, any script. bcrypt reads only 72 bytes and a Telugu letter takes 3, so answer 422 above 72 bytes when it is **set**, rather than cut it short |
| `mobile_number` | text | Only for the old server. Sent when `login` is a mobile number |
| `pin` | text | Only for the old server. Sent when the password happens to be 6 digits |

When `login` is there, ignore the last two. When it is not, an old app is asking: use `mobile_number` and `pin`.

The existing hash can stay: a PIN is a password of 6 digits. Nobody has to choose a new one.

`200` as before, with the farmer ID in `employee_id`. The app shows it in the farmer's profile.

```json
{
  "access_token": "eyJ...",
  "refresh_token": "eyJ...",
  "token_type": "bearer",
  "user": {
    "id": "5b0c1f7e-3d0e-4a53-9a3f-6f3a5e0b7a11",
    "employee_id": "SG104233",
    "name": "Boya Narasimhulu",
    "role": "farmer",
    "mobile_number": "9848012345",
    "profile_photo_url": null
  }
}
```

| Status | When |
|---|---|
| 401 | Wrong password, or nobody with that login. The same text for both |
| 403 | Account blocked |
| 422 | `login` is neither form, or a field is missing |
| 429 | 5 wrong passwords in a row for one **account**. Locked for 15 minutes |

Count wrong tries on the account, not on the text that was typed. Otherwise the mobile number and the farmer ID give ten tries instead of five.

`GET /users/me` returns the same `user` object, also with `employee_id`.

### 1.3 `PUT /auth/farmer/pin` (changed)

The path stays. Fields ending in `_pin` are for the old server.

```json
{ "current_password": "246810", "new_password": "mango tree 7", "current_pin": "246810" }
```

`204`, no body.

| Status | When |
|---|---|
| 400 | `current_password` is wrong. **Never 401**: the app would sign the farmer out |
| 422 | `new_password` is shorter than 6 or longer than 64, or too easy |
| 429 | 5 wrong tries, the same counter as the sign-in |

*Too easy* is what the app checks as well: all characters the same, or each one step up or down from the one before (`111111`, `123456`, `987654`, `abcdef`).

### 1.4 `PUT /farms/{farm_id}/farmer-login` (changed)

```json
{ "password": "mango tree 7" }
```

`pin` comes with it when the password is 6 digits. `204`, no body. The rules for the password are those of 1.3; everything else stays as in A5.

### 1.5 The farmer ID for staff

Add `farmer_code` to the farmer inside `GET /farms` and `GET /farms/{id}`, so an executive can tell a farmer their ID. `null` while the farmer has no account.

```json
{ "farmer": { "name": "Boya Narasimhulu", "farmer_code": "SG104233" } }
```

---

## 2. Procurement

One **pickup** is one load of one crop from one farm.

```
planned ──weigh──▶ weighed ──receive──▶ received ──pay──▶ paid
   └────cancel───▶ cancelled
```

Every other step answers `409`. There is one exception: the same step with the same values again answers `200` with the pickup as it is. A phone that never got the first answer asks again.

| # | Route | Who |
|---|---|---|
| 2.1 | `GET /procurement` | Executive (pickups of their farms), admin (all) |
| 2.2 | `POST /procurement` | Executive of the farm, admin |
| 2.3 | `POST /procurement/{id}/weigh` | Executive of the farm, admin |
| 2.4 | `POST /procurement/{id}/receive` | Executive of the farm, admin |
| 2.5 | `POST /procurement/{id}/cancel` | Executive of the farm, admin |
| 2.6 | `POST /procurement/{id}/pay` | Admin |
| 2.7 | `GET /procurement/rates` | Staff |
| 2.8 | `PUT /procurement/rates` | Admin |
| 2.9 | `GET /farmer/procurement` | Farmer (their own farms) |

A pickup of a farm that is not theirs answers `404`.

### The pickup

All routes that return a pickup return this. In every list too: the app opens a pickup from the list and works without signal, so there is no route for a single one.

```json
{
  "id": "7d2f3f0a-8d57-4c1e-9a4f-1a2b3c4d5e6f",
  "number": "P-1044",
  "farm_id": "0f1c8f9a-62a5-4b8e-8f0c-1f6a0f1b2c3d",
  "farm_name": "Canal side farm",
  "farmer_name": "Boya Narasimhulu",
  "farmer_mobile_number": "9848012345",
  "place": "Kadiri, Sri Sathya Sai",
  "crop": "Jackfruit",
  "pickup_date": "2026-12-28",
  "expected_kg": 300,
  "note": "Gate at the canal bridge",
  "executive_name": "Rahul Sharma",
  "status": "paid",
  "weighing": {
    "crates": [
      { "gross_kg": 26.5, "tare_kg": 1.5 },
      { "gross_kg": 25.1, "tare_kg": 1.5 }
    ],
    "grade": "B",
    "rate_per_kg_paise": 3200,
    "cut_percent": 5,
    "cut_reason": "wet",
    "signature": [[[0.1, 0.6], [0.16, 0.3], [0.22, 0.65]]],
    "weighed_at": "2026-12-28T04:30:00Z"
  },
  "amount_paise": 147700,
  "received_kg": 48.2,
  "received_at": "2026-12-28T11:10:00Z",
  "paid_at": "2026-12-30T09:15:00Z",
  "reference": "UTR 447103",
  "cancel_reason": null
}
```

| Field | Type | Notes |
|---|---|---|
| `number` | text | Short and readable, counted up by the server |
| `status` | text | `planned`, `weighed`, `received`, `paid`, `cancelled` |
| `expected_kg` | number | A guess, for the number of crates to bring |
| `executive_name` | text | Who planned it |
| `weighing` | object or `null` | `null` until it is weighed |
| `crates` | list, 1 to 200 | In the order they were weighed |
| `grade` | text | `A`, `B` or `C` |
| `cut_percent` | number, 0 to 30 | Weight that is not paid for |
| `cut_reason` | text or missing | `wet`, `damaged`, `dirt`, `unripe`. Required when `cut_percent` is above 0 |
| `signature` | list of strokes | Each stroke is a list of points, each point `[x, y]` from 0 to 1. Store it as JSON; it is drawn again on the slip |
| `amount_paise` | whole number or `null` | See below. `null` while the crop has no rate |
| `received_kg` | number or `null` | What the load weighed at the store |

### How the amount is worked out

The phone shows the farmer an amount and the farmer signs for it. The server has to reach the same one:

```
net_kg   = sum of (gross_kg − tare_kg), rounded to 3 decimals
paid_kg  = net_kg × (1 − cut_percent / 100)
rupees   = paid_kg × rate_per_kg_paise / 100, rounded to the nearest whole rupee, half up
amount_paise = rupees × 100
```

The pickup above: 51.6 − 3 = 48.6 kg, less 5% is 46.17 kg, at ₹32 is 1477.44, so ₹1,477 and `147700`.

Use `Decimal`, not `float`. Python's `round()` rounds halves to the even number, so use `ROUND_HALF_UP`.

### 2.1 `GET /procurement`

`?page=1&page_size=100`. `PaginatedResponse` of pickups, newest `pickup_date` first, then by `id`. An empty list is `200`.

### 2.2 `POST /procurement`

Header `Idempotency-Key: <uuid>`, required.

```json
{
  "farm_id": "0f1c8f9a-62a5-4b8e-8f0c-1f6a0f1b2c3d",
  "crop": "Jackfruit",
  "pickup_date": "2027-01-04",
  "expected_kg": 300,
  "note": "Gate at the canal bridge"
}
```

`201` with the pickup. The same key again gives the first one back. `note` is optional, 300 characters at most.

| Status | When |
|---|---|
| 404 | No such farm, or not theirs |
| 422 | `expected_kg` is 0 or less, the day is in the past (Indian time), or the header is missing |

### 2.3 `POST /procurement/{id}/weigh`

Header `Idempotency-Key: <uuid>`, required. The body is the `weighing` object above.

`200` with the pickup, now `weighed`.

| Status | When |
|---|---|
| 409 | It is not `planned` any more, and this is not the same key |
| 422 | No crates, a crate that weighs no more than when empty, a grade that is not known, `cut_percent` without a reason, no signature, or `weighed_at` in the future |

**Weighings arrive late.** Farms often have no signal. The app keeps the weighing and sends it when the signal is back, which can be a day later. So:

- `weighed_at` is when it happened. Use it for the date of the sale and for the rate, not the time the request arrives.
- `rate_per_kg_paise` is what the farmer saw and signed for. Accept it when it was the rate for that crop and grade at any time in the 3 days before `weighed_at`. The phone may not have heard of a new rate.
- If it was not, answer `409` with a `detail` that a person understands. Never change the price quietly after somebody has signed for it.
- A refused weighing stays on the executive's phone with your `detail` on the pickup's page, and can be checked, signed and sent again under a new key.
- `0` means the phone had no rate. Accept it, leave `amount_paise` `null`, and set the amount once the admin sets a rate for the crop.

**One set of accounts.** In the same transaction create the `buyback_sales` row that already exists (`sold_on` from `weighed_at` in Indian time, `quantity_kg` = `paid_kg`, rate and amount as above) and keep its id on the pickup. Add `pickup_id` (`null` for older sales) to the sales in `GET /farmer/buyback`: a tap on the sale opens its weighing slip. With no rate, create the sale when the amount is set.

### 2.4 `POST /procurement/{id}/receive`

```json
{ "received_kg": 48.2 }
```

`200` with the pickup, now `received`. `received_at` is the server's time. The amount does **not** change: the farmer signed for the weight at the farm. The page shows the difference, so losses on the road can be seen.

`409` when it is not `weighed`. `422` when the weight is 0 or less.

### 2.5 `POST /procurement/{id}/cancel`

```json
{ "reason": "Rain" }
```

`200` with the pickup, now `cancelled`, and `cancel_reason` as sent (200 characters at most). Only a `planned` pickup can be cancelled, otherwise `409`. Leave cancelled ones out of `GET /farmer/procurement`.

### 2.6 `POST /procurement/{id}/pay`

Admin only. Header `Idempotency-Key: <uuid>`, required.

```json
{ "reference": "UTR 447103" }
```

The office sends the money at the bank first. This records it. In one transaction: create the `buyback_payouts` row, set `payout_id` on the sale, set the pickup to `paid`.

| Status | When |
|---|---|
| 403 | Not an admin |
| 409 | Not `received`, there is no amount yet, or the sale was already paid through `POST /farms/{farm_id}/buyback/payouts` |
| 422 | `reference` is shorter than 4 or longer than 60, or the header is missing |

The existing payout route must set the pickup to `paid` as well when it pays a sale that came from one.

### 2.7 `GET /procurement/rates`

```json
{
  "items": [
    { "crop": "Jackfruit", "grade_a_paise": 4000, "grade_b_paise": 3200, "grade_c_paise": 2400 }
  ],
  "total": 1, "page": 1, "page_size": 100
}
```

Today's rates, one row for each crop, sorted by crop.

### 2.8 `PUT /procurement/rates`

One crop, the same shape as an item above. `200` with it, or `204`.

- Each change is a **new row** with `valid_from`, as `buyback_rates` does. Old rates are needed for weighings that arrive late.
- Compare crops without capitals and outer spaces, so `jackfruit` and `Jackfruit` are one crop.
- `422` when a rate is 0 or less, or a better grade costs less than a worse one.

This takes the place of the single rate in `buyback_rates`. Keep `rate_per_kg_paise` in `GET /farmer/buyback` as the grade A rate of the farmer's crop, and `0` when there is none.

### 2.9 `GET /farmer/procurement`

`PaginatedResponse` of pickups for all farms of the signed-in farmer, without the cancelled ones. Leave out `note`: it is written for the driver.

### Table

```
pickups
  id                uuid, primary key
  number            integer from a sequence, unique; sent as "P-1044"
  farm_id           → farms, not null, indexed
  crop              varchar(255), not null
  pickup_date       date, not null, indexed
  expected_kg       numeric(12,3), check > 0
  note              varchar(300)
  status            enum, not null, indexed
  planned_by        → users, not null
  plan_key          uuid, unique with planned_by
  weighing          jsonb: crates and signature
  grade             char(1)
  rate_per_kg_paise bigint
  cut_percent       numeric(4,1)
  cut_reason        varchar(20)
  net_kg            numeric(12,3)
  weighed_at        timestamptz
  weighed_by        → users
  weigh_key         uuid
  sale_id           → buyback_sales, unique
  received_kg       numeric(12,3)
  received_at       timestamptz
  received_by       → users
  cancel_reason     varchar(200)
  created_at        timestamptz, not null

crop_rates
  id, crop, grade_a_paise, grade_b_paise, grade_c_paise, valid_from, set_by
```

Lock the pickup row (`SELECT ... FOR UPDATE`) in every step, so two people pressing at once cannot both succeed.

---

## 3. App settings and closing for work

### 3.1 `GET /config` (more fields)

No login needed. All new fields may be missing or `null`. The app asks on every start.

```json
{
  "farm_visit_cooldown_days": 30,
  "executive_assignment_radius_km": 70,
  "max_voice_note_seconds": 150,
  "min_app_version": "1.0.12",
  "latest_app_version": "1.0.18",
  "update_url": "https://play.google.com/store/apps/details?id=...",
  "office_mobile_number": "9123456789",
  "maintenance": null
}
```

| Field | What the app does |
|---|---|
| `min_app_version` | An older app shows only "Get the new app" with a button to `update_url` |
| `latest_app_version` | An older app shows a line on the App status page. It keeps working |
| `office_mobile_number` | The number on the "server is down" and "closed" pages |
| `maintenance` | `{ "message": "...", "until": "2027-01-02T20:30:00Z" }` closes the app with a page that says so and shows the time. Both fields are optional. It opens by itself when this is `null` again |

Read these from settings, so that changing them needs no release. Raise `min_app_version` only after the new version can be installed by everybody.

### 3.2 Answers that every route may give

| Status | Body | What the app does |
|---|---|---|
| 503 | `{ "detail": "...", "code": "maintenance" }` | Shows the closed page. Without the `code` it is a server that is down, and the app tries again by itself |
| 426 | `{ "detail": "..." }` | Shows "Get the new app" |

### 3.3 `GET /health`

Exists. It must answer without a login and stay fast. The app asks it after a failure, with 4, 8, 15 and then 30 seconds in between, to know when the server is back.

---

## 4. Orders and payments for staff

The staff pages for orders, payments, products, buyback, test reports, photos and videos use the routes that are already on the branch `farmer-app`. All of them were tried from the app's own code against that branch and a local database on 1 January 2027. Nothing has to change in them.

Three reads are missing.

### 4.1 `GET /farms/{farm_id}/farmer-balance`

Who: an admin, or an executive who may see the farm. It is what the farmer reads at `GET /farmer/balance`, for the farmer of this farm, over all of their farms.

```json
{
  "billed_paise": 1870000,
  "paid_paise": 1472000,
  "under_review_paise": 150000,
  "points": 250,
  "points_value_paise": 25000
}
```

`points_value_paise` is what all the points together take off an order: `points` times `POINT_VALUE_PAISE`, and 0 while points cannot be used.

The app uses it for the line "Suresh still owes ₹3,980" and for "Use 250 points" on a new order. Until it is there both stay away, so staff cannot use a farmer's points.

### 4.2 `GET /payments` for executives

Today it is for admins only. An executive should get the payments they wrote down themselves, in the same shape, with `status` and `reject_reason`. Otherwise they never learn that the office did not find the money. The app does not show such a page yet; it is added when the route is there.

### 4.3 `GET /farms/{farm_id}/reports` for staff

The soil and water reports of a farm, newest first, as the farmer gets them. Staff can send a report today but cannot see earlier ones. The app adds the list when the route is there.

---

## 5. Smaller things

| What | Why |
|---|---|
| `preview_url` on photos and videos in `GET /media`, about 40 pixels wide | The app shows it, out of focus, until the picture has loaded. Without it there is a plain coloured one |
| Leads for admins: put `GET /interactions` live (it is on the branch `farmer-app`), and let super admins use `POST /interactions`, `GET /interactions/{id}` and `PATCH /interactions/{id}` too | Admins now add leads in the app and read those of every executive. Save the admin's own id as `executive_id`. An admin changes only the leads they added. Until then the app says "Leads for admins are not switched on yet" |
| `executive_name` on each lead in `GET /interactions` | The app looks the name up in the team. Somebody who has left the team has no name there |
| Gzip on all JSON answers | Farm lists get about ten times smaller on a slow line. `GZipMiddleware`, `minimum_size=1000` |
| `ETag` or `Cache-Control` on `GET /config` and `GET /procurement/rates` | They are asked for often and hardly ever change |
| The visit questions in Telugu and Kannada | They are stored in English only, so half of the form stays English. The app now sends `Accept-Language: en`, `te` or `kn` with every request. Add `label_te` and `label_kn` beside each `label` (questions, options, matrix rows and columns), and answer with the one that was asked for in the same `label` field. Keep `value` and `key` as they are: the app draws a plant for `excellent`, `good`, `fair` and `poor`. Words in brackets at the end of a label, as in `Good (Minor issues, full growth)`, are shown smaller on a second line |
| `detail` in the asked language | The app shows it to the person as it is |
| Keep one server awake | After a quiet time the first request waits for the server to start. The app now says "Waking up Shine Gold", but the wait is still there |

---

## 6. Questions for Shine Gold

1. Which crops are bought by grade, and what are today's rates for A, B and C?
2. Does an executive decide the grade alone, or does the store check it?
3. What is the most that may be cut from the weight? The app stops at 30%.
4. When the load weighs less at the store, who carries the loss? The app pays for the weight at the farm.
5. How soon after the pickup is the farmer paid? The app promises no date.

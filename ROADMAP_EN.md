# ROADMAP DEFINITIVO — Personal GP

## Product Vision

A **personal financial engineering tool** that lets you:

* Visualize future debt before spending
* Make decisions before acting
* Keep full control without any cloud dependency

> "Before you spend, understand your future."

---

# PRINCIPLES

* Local-first — no cloud, ever
* Real privacy: data never leaves your devices
* Android = source of truth
* Windows = read and visualization client
* Visualization over raw numbers
* Decision before action
* Personal use only — not built for distribution

---

# TECH STACK DECISIONS

| Layer | Choice | Reason |
|---|---|---|
| Mobile | Flutter (Android) | Single codebase shared with desktop |
| Desktop | Flutter (Windows) | Native app, no web, shares all business logic |
| Database | Isar | Works natively on Android + Windows, fast, actively maintained |
| Encryption | Isar built-in AES-256 + PIN-derived key | Simple, no extra packages, real encryption |
| Local sync | `flutter_nsd` + TCP | Reliable mDNS on both platforms, mobile-master |
| State management | Riverpod | Less boilerplate than Bloc, compile-time safety |
| Flutter version | 3.34.x (stable) | Avoid 3.35+ Windows performance regressions |

### Encryption detail
Isar opens with an encryption key derived from the user's PIN using PBKDF2.
No data is stored in plain text. The PIN never leaves the device.
Base64 is NOT used as encryption — it is only used for data transfer during local sync.

### Currency
Each record stores an `amount` (double) + `currency` (string: "CLP", "USD", "EUR", etc.).
No exchange rate conversion — amounts are stored as-entered.

---

# DESIGN SYSTEM

## Light
* Background: `#FFFFFF`
* Cards: `#F8FAFC`
* Text: `#0F172A`
* Secondary: `#64748B`
* Accent: `#F97316`
* Borders: `#E5E7EB`

## Dark
* Background: `#0B0F19`
* Cards: `#111827`
* Text: `#F9FAFB`
* Secondary: `#9CA3AF`
* Accent: `#F97316`
* Borders: `#1F2937`

## States
* Success: green
* Warning: yellow
* Danger: red

## Rules
* Orange = action and interaction only
* Never use orange on long text
* Use orange for buttons, graphs, and highlights

---

# NAVIGATION

## Bottom Tabs (Android)
* Home
* Simulation
* Settings

## FAB
* Only on Home screen
* Opens "add purchase" flow
* Non-intrusive

---

# STAGE 1 — CORE MOBILE (Android)

## Data Model

### Card
| Field | Type | Notes |
|---|---|---|
| id | auto | |
| name | string | e.g. "Visa BCI" |
| currency | string | "CLP", "USD", etc. |
| closing_day | int | Day of month (1–31) |
| payment_day | int | Day of month (1–31) |
| color_hex | string | Card color for UI |

### InstallmentPurchase
| Field | Type | Notes |
|---|---|---|
| id | auto | |
| card_id | reference | |
| description | string | e.g. "Notebook" |
| total_amount | double | |
| installment_count | int | Number of installments |
| start_year_month | string | "2026-05" format |
| created_at | datetime | |

### Installment (auto-generated)
| Field | Type | Notes |
|---|---|---|
| id | auto | |
| purchase_id | reference | |
| year_month | string | "2026-06" |
| amount | double | total / count |
| paid | bool | default false |

## Logic
* Auto-generate installments on purchase creation
* Calculate monthly debt per card
* Calculate total monthly debt across all cards
* Calculate card usage percentage (amount used / limit)

## UI
* Card dashboard with usage bars
* Card detail with monthly graph (next 12 months)
* Purchase list per card

## CRUD
* Add / Edit / Delete card
* Add / Edit / Delete purchase

## Security
* PIN required on app open
* Biometric unlock (fingerprint) as alternative
* Isar database encrypted with PIN-derived AES-256 key

## Definition of Done
- [ ] Can add a card with name, currency, closing day, payment day
- [ ] Can register an installment purchase on a card and see it broken into monthly amounts
- [ ] Dashboard shows total debt per month for the next 12 months
- [ ] Data persists after closing the app
- [ ] PIN blocks access on reopen

---

# STAGE 2 — SIMULATION (KEY FEATURE)

## Input
* Amount
* Number of installments
* Target card

## Processing
* Runs in memory — nothing is saved
* Calculates what each month would look like if this purchase existed

## Output
* Month-by-month comparison: current vs with new purchase
* Monthly impact delta per month
* Visual bar chart showing the difference
* Simple text insight: "Your debt in August would increase by $X"

## Definition of Done
- [ ] Can enter amount + installments + card without saving anything
- [ ] See side-by-side or overlay chart: current vs projected debt
- [ ] Each month shows the delta clearly
- [ ] Closing simulation returns to previous state with no changes saved

---

# STAGE 3 — DESKTOP (Windows)

## Platform
* Windows native Flutter app
* Single-window only (avoids Flutter 3.35+ multi-window regressions)
* Stay on Flutter 3.34.x

## Capabilities
* View all cards and purchases (read-only primary mode)
* Basic add/edit for purchases (desktop as secondary input)
* Same design system as mobile

## Limitations
* No simulation on desktop in this stage
* No PIN/biometric (Windows session is assumed secure)
* Desktop reads synced data — if not synced, shows last synced state

## Definition of Done
- [ ] Windows app opens and displays all cards and purchases from last sync
- [ ] Can add a new purchase from desktop
- [ ] UI matches mobile design system (colors, fonts, card layout)

---

# STAGE 4 — LOCAL SYNC

## Discovery
* `flutter_nsd` for mDNS service broadcasting (Android) and discovery (Windows)
* Android broadcasts a named service on local WiFi
* Windows scans for it automatically

## Pairing
* First connection requires a 6-digit pairing code shown on mobile
* Code expires after 60 seconds
* Paired devices are remembered

## Sync Protocol
* Mobile is always the master — mobile data overwrites desktop
* Transfer via TCP on local network
* Data is Base64-encoded during transfer (encoding only, not encryption)
* Full dataset sync on each connection (no delta sync in this stage)

## States
| State | Meaning |
|---|---|
| SYNCED | Desktop matches mobile |
| STALE | Last sync was more than 24h ago |
| DISCONNECTED | Mobile not found on network |

## Protection
* Automatic backup of desktop data before any overwrite
* Backup kept as a single `.gpbackup` file

## Definition of Done
- [ ] Desktop finds Android phone automatically on same WiFi
- [ ] First connection requires pairing code confirmed on mobile
- [ ] After sync, all mobile data appears on desktop with SYNCED status
- [ ] A backup file is created before each overwrite

---

# STAGE 5 — ADVANCED SYNC

* Snapshot comparison (hash-based change detection)
* Conflict detection with timestamp comparison
* Selective conflict resolution UI
* Incremental sync (only changed records)

> Note: Only needed if full sync in Stage 4 becomes too slow with large datasets.

---

# STAGE 6 — SECURITY HARDENING

* Encrypted backup files (not plain export)
* Encrypted transfer during sync (TLS or AES on TCP)
* Session timeout (auto-lock after X minutes)
* Export encrypted snapshot for manual backup

---

# STAGE 7 — INTEGRITY

* Input validation on all financial fields
* Orphan detection (installments without purchases)
* Automatic integrity check on app start
* Recovery from corrupted Isar database using backup

---

# STAGE 8 — GOALS

## Entity: Goal
| Field | Type | Notes |
|---|---|---|
| id | auto | |
| name | string | e.g. "New laptop" |
| target_amount | double | |
| currency | string | |
| monthly_contribution | double | |
| created_at | datetime | |

## Logic
* Calculate months to reach goal at given monthly contribution
* Show estimated completion date

## Simulation integration
* When simulating a purchase, show impact on active goals (time pushed back)

## Definition of Done
- [ ] Can create a goal with target amount and monthly contribution
- [ ] See estimated completion date
- [ ] Simulation screen shows how a new purchase delays active goals

---

# STAGE 9 — AI (FUTURE)

* Automatic spending categorization
* Monthly spending pattern analysis
* Personalized recommendations
* Optimization suggestions

> Requires enough historical data. Only meaningful after 6+ months of real usage. No timeline defined.

---

# REMOVED FEATURES

## Email automation (originally Stage 9)
**Removed permanently.**
- Requires invasive email permissions (Android restricts these severely)
- App Store / Play Store policies make this high-risk for distribution
- Violates the privacy-first principle of the project
- Manual entry keeps data clean and intentional

---

# MVP DEFINITION

A real MVP is reached when all of the following are true:

* [ ] Android app: add cards, add installment purchases, view monthly debt dashboard
* [ ] Simulation works in memory: shows impact before committing
* [ ] PIN + biometric protection active
* [ ] Data survives reinstall (Isar persists)
* [ ] Navigation is clear (3 tabs: Home, Simulation, Settings)

Desktop and sync are NOT required for MVP.

---

# COMPLEXITY EVALUATION

## Non-negotiable (build first)
* Core Mobile — Stage 1
* Simulation — Stage 2

## Important but after MVP
* Desktop — Stage 3
* Local Sync — Stage 4
* Security hardening — Stage 6

## Advanced (no timeline)
* Advanced Sync — Stage 5
* Integrity — Stage 7
* Goals — Stage 8
* AI — Stage 9

---

# STRATEGY

* Build one stage at a time
* Validate with real daily use before moving to next stage
* Do not start sync before the mobile app is stable for at least 2 weeks
* Desktop is a visualization tool — do not let it block mobile progress

---

# FINAL NOTE

> "A good financial tool doesn't show you the past — it anticipates your future."

This is a personal tool built for control and clarity.
No cloud. No telemetry. No accounts. No subscriptions.
Your data stays on your hardware.

# GMS Mobile — Post-Login UI & Tracking Redesign Log

> **Date**: `2026-12-21`  
> **Scope**: Post-login experience only. **Intro → Login → OTP → Verified flow was NOT modified.**  
> **Design Goal**: Low-literacy, Hindi-first, elderly-friendly UI with Amazon/Swiggy-style live complaint tracking and catchy status colors—layered on top of the unified **Glacier Blue** theme (`assets/COLOR/Glacier_blue.jpg`).

---

## 1. Catchy Order-Tracking Status Palette (`lib/core/theme/app_theme.dart`)

| Stage | Backend Status | Color Token | Hex (Text / Dot) | Soft Background | Icon |
|---|---|---|---|---|---|
| **1. Received** | `SUBMITTED` | `stageReceived` | `#4F46E5` (Indigo) | `#EEF2FF` | `Icons.mark_email_read_rounded` |
| **2. Reviewing** | `IN_REVIEW` | `stageReview` / `stageReviewDot` | `#D97706` / `#F59E0B` (Amber) | `#FFFBEB` | `Icons.visibility_rounded` |
| **3. Working On It** | `IN_PROGRESS` | `stageProgress` | `#1579E6` (Cobalt Blue) | `#EAF6FF` | `Icons.engineering_rounded` |
| **4. Resolved** | `RESOLVED` / `CLOSED` | `stageResolved` / `stageResolvedDot` | `#059669` / `#10B981` (Emerald) | `#ECFDF5` | `Icons.verified_rounded` |
| **Delayed / Overdue** | `isOverdue == true` | `stageOverdue` | `#DC2626` (Coral Red) | `#FEF2F2` | `Icons.priority_high_rounded` |

Updated `buildGrievanceStatusBadge` in [status_badges.dart](file:///E:/GS/GS_MOBILE/lib/widgets/status_badges.dart) to use these exact colors and friendlier icons (`RECEIVED`, `IN REVIEW`, `IN PROGRESS`, `RESOLVED`).

---

## 2. New Reusable Tracking Widget (`lib/widgets/grievance_progress_tracker.dart`)

- **`GrievanceStage` enum**: Bilingual (`EN` / `हिन्दी`) labels, plain-language descriptions, stage colors, and icons.
- **`GrievanceProgressTracker.compact`**:
  - Horizontal 4-step animated progress bar (`●━━●━━○━━○`).
  - Subtle breathing pulse (`1800ms`) on the active step (respects `MediaQuery.disableAnimationsOf(context)`).
  - Smooth `500ms Curves.easeOutCubic` connecting line fill.
  - Used with labels on the **Home Spotlight Card**, and compact (dots + bars) inside every **`GrievanceCard`**.
- **`GrievanceVerticalTimeline`**:
  - Full vertical delivery-tracking timeline for **`GrievanceDetailScreen`**.
  - Shows completed checkmarks, active ringed icon, plain-language step meanings, timestamps, department/assigned officer, expected SLA date, and a reassuring Coral Red banner if overdue.

---

## 3. Navigation & Screen-by-Screen Changes

### A. 3-Tab Employee Bottom Navigation Bar (`lib/widgets/app_shell.dart`)
- Added `_EmployeeBottomNav` (`70dp` tall, `26dp` icons, always-visible bilingual labels) exclusively for `UserRole.employee`:
  1. **Home / होम** → `/employee`
  2. **Track / ट्रैक करें** → `/employee/grievances`
  3. **Updates / अपडेट** → `/notifications` (with live unread WebSocket badge)

### B. Employee Home Screen (`lib/screens/employee_dashboard_screen.dart`)
- Simplified hero greeting card with a single **`54dp`-tall `+ New Grievance` button** (`AppGradients.darkHeroCard`).
- Added **`_LiveTrackingSpotlight`** pinning the user's most recent active complaint with the full labeled horizontal `GrievanceProgressTracker.compact`.
- Updated the **2×2 KPI Grid** (`Total`, `Open`, `Urgent`, `Resolved`) to use the catchy stage colors (`Indigo`, `Amber`, `Coral Red`, `Emerald`) with soft icon badges; tapping any card redirects to `/employee/grievances?filter=...`.

### C. Grievance Cards (`lib/widgets/grievance_card.dart`)
- Left accent stripe now uses `GrievanceStage.fromStatus(status).dotColor` (or `stageOverdue` when delayed).
- Embedded compact 4-dot `GrievanceProgressTracker.compact(showLabels: false)` directly inside every card so users see progress while scrolling.

### D. Grievance Detail Screen (`lib/screens/grievance_detail_screen.dart`)
- Added **`GrievanceVerticalTimeline(grievance: g)`** right at the top above `_buildMainTicketCard(g)` for instant order-tracking visibility.

### E. 3-Step Guided "Submit Grievance" Wizard (`lib/screens/submit_grievance_screen.dart`)
Replaced the single long form with a calm, elderly-friendly **3-step wizard** (`52dp` **Back / Next / Submit** bar + animated `STEP X OF 3` progress bar):
1. **Step 1 — What is the issue?**: Read-only **HR** badge + large 2×2 **visual category icon cards** (auto-icon matched by category name instead of a small dropdown).
2. **Step 2 — Tell us about it**: Large **Subject** input (still sent as `title` in API payload), prominent **`Voice Input / बोलकर लिखें`** button (`hi-IN` default when Hindi is active), large **Description** input, and color-coded 2×2 **Priority pills** (`LOW`, `MEDIUM`, `HIGH`, `URGENT`).
3. **Step 3 — Proof & Privacy**: Big **`Choose File`** card (max 10 MB) + clear **`Submit Anonymously`** toggle card with visual icon/color feedback.

---

## 4. Untouched Areas
- `IntroScreen`, `LoginScreen`, `OtpVerificationScreen`, `VerifiedScreen`, `OtpDarkTheme`, `IntroSilk` — preserved 100% untouched as requested.
- All REST API contracts (`POST /api/v1/grievances` with HR `departmentId` & `title`, WebSocket STOMP subscriptions, bilingual `l10n`) remain fully intact.

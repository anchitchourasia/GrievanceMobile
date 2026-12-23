# mobilelog — GMS Mobile (`gms_mobile`) Complete Project Context & Logs

> **Generated**: `2026-12-21T10:11:31+05:30`  
> **Last Updated**: `2026-12-21T13:37:03+05:30`  
> **Workspace**: `E:\GS\GS_MOBILE`  
> **Package Name**: `gms_mobile` (`version: 1.0.0+1`, `publish_to: 'none'`)  
> **Android App Label**: `GMS` (`applicationId: com.example.flutter_demo_app`)  
> **iOS Bundle Name**: `GMS` / Display Name: `GMS`

---

## 1. Project Overview

**GMS Mobile** is a **Flutter** multi-tenant workplace **Grievance Management System (HEG)** mobile application designed as a 1:1 behavioral replica (with additional mobile-native enhancements) of the Angular web app (`grievance-system-web`).

### Environment & Toolchain
| Item | Value |
|---|---|
| OS | Windows (PowerShell 5.1) |
| Flutter Version | `3.38.7` (channel `stable`, revision `3b62efc2a3`, `2026-01-13`) |
| Dart SDK | `3.10.7` (`environment.sdk: ^3.10.7`) |
| DevTools | `2.51.1` |
| Backend Base URL | `http://192.168.8.28:8040` (configurable via `--dart-define=API_BASE_URL=...`) |
| API Prefix | `/api/v1` → `http://192.168.8.28:8040/api/v1` |
| Auth Mechanism | Passwordless 6-digit OTP → JWT Bearer Token |
| Multi-Tenancy | Scoped by `companyId` / `companyName` in `AuthUser` |
| Target Platforms | Android, iOS, Web, Windows, macOS, Linux (primary focus: Android & iOS) |

### Dependencies (`pubspec.yaml`)
| Package | Version | Purpose |
|---|---|---|
| `cupertino_icons` | `^1.0.8` | iOS-style icons |
| `dio` | `^5.11.1` | HTTP client, interceptors, multipart uploads, binary downloads |
| `flutter_secure_storage` | `^11.2.0` | Secure persistence for JWT token, expiry, and cached `AuthUser` |
| `flutter_riverpod` | `^3.3.2` | State management (`Provider`, `Notifier`, `NotifierProvider`) |
| `go_router` | `^17.5.0` | Declarative routing with auth & RBAC redirects |
| `file_picker` | `^13.6.0` | Document/image attachment picking (max 10 MB client-side check) |
| `path_provider` | `^2.1.6` | Temporary directory lookup for downloaded attachments |
| `open_filex` | `^5.0.0` | Opening downloaded attachments natively |
| `flutter_tts` | `^4.2.5` | Text-to-Speech (`en-IN` / `hi-IN`) for grievance descriptions & replies |
| `speech_to_text` | `^7.4.0` | Voice dictation (`en-IN` / `hi-IN`) on grievance submission |
| `intl` | `^0.20.3` | Date/time formatting (`dd MMM yyyy, hh:mm a`) |
| `flutter_lints` *(dev)* | `^6.0.0` | Recommended Dart/Flutter lints |

---

## 2. Project Directory & Source Inventory

### Top-Level Structure
- `lib/` — Application Dart source (30 files, 7,796 total lines)
- `test/widget_test.dart` — Unit & widget tests (143 lines)
- `shaders/liquid_glass.frag` — GLSL fragment shader (113 lines, **currently unregistered in `pubspec.yaml`**)
- `MOBILE_REPLICA_SPEC.md` — Original 1:1 replica specification (252 lines, 15,694 bytes)
- `README.md` — Default Flutter starter README
- `pubspec.yaml` / `pubspec.lock` — Dependencies & configuration
- `analysis_options.yaml` — Uses `package:flutter_lints/flutter.yaml` with default rules
- `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/` — Platform runners

### `lib/` File Inventory
| File | Lines | Bytes | Responsibility |
|---|---:|---:|---|
| `lib/main.dart` | 42 | 1,108 | App entrypoint, `ProviderScope`, boot splash while session initializes |
| `lib/core/config/app_config.dart` | 17 | 523 | `apiBaseUrl`, `apiPrefix`, storage keys, `maxAttachmentBytes` (10 MB) |
| `lib/core/network/api_client.dart` | 149 | 4,544 | `ApiException` mapping + `ApiClient` Dio instance & JWT/401 interceptors |
| `lib/core/routing/app_router.dart` | 102 | 3,106 | `GoRouter` config with auth & role-based route guards |
| `lib/core/storage/secure_session_storage.dart` | 97 | 2,622 | `SessionStorage` abstract interface + `SecureSessionStorage` implementation |
| `lib/core/theme/app_theme.dart` | 244 | 8,228 | Color palette, radii, shadows, Material 3 light theme |
| `lib/models/auth_models.dart` | 114 | 3,078 | `UserRole`, `AuthUser`, `OtpRequestResponse`, `OtpVerifyResponse` |
| `lib/models/grievance_models.dart` | 331 | 9,844 | `Department`, `Category`, `ManagedUser`, `Company`, `GrievanceAttachment`, `GrievanceReply`, `Grievance`, `AdminDashboardStats` |
| `lib/models/notification_models.dart` | 68 | 1,939 | `NotificationType` enum & `AppNotification` model |
| `lib/providers/app_providers.dart` | 167 | 4,694 | DI providers, `AuthNotifier`/`AuthState`, `UnreadCountNotifier` |
| `lib/services/auth_service.dart` | 49 | 1,388 | OTP request/verify & `/auth/me` |
| `lib/services/grievance_service.dart` | 144 | 4,113 | Departments, categories, employee grievances, attachments, replies |
| `lib/services/admin_service.dart` | 205 | 5,623 | Admin dashboard, queue filters, assign/status/SLA, master data & users CRUD |
| `lib/services/notification_service.dart` | 57 | 1,557 | Notifications list, unread count, mark read, mark all read |
| `lib/services/super_admin_service.dart` | 53 | 1,435 | Tenant companies list, create, toggle active status |
| `lib/screens/login_screen.dart` | 652 | 22,125 | 2-step OTP login, live timers, paste support, QA test accounts |
| `lib/screens/employee_dashboard_screen.dart` | 400 | 15,294 | Employee KPI cards, search/priority filter, grievance list |
| `lib/screens/submit_grievance_screen.dart` | 539 | 22,305 | New grievance form, voice dictation (STT), file attachment, anonymous toggle |
| `lib/screens/grievance_detail_screen.dart` | 1,103 | 40,905 | Full ticket detail, TTS, attachments, admin assign/status/SLA, chat sheet launch |
| `lib/screens/admin_dashboard_screen.dart` | 452 | 16,906 | Admin 7-KPI dashboard, multi-filter queue |
| `lib/screens/admin_manage_screen.dart` | 525 | 17,557 | 3-tab master data: Departments, Categories, Employees & Admins |
| `lib/screens/assignment_confirmation_screen.dart` | 162 | 5,197 | Dedicated confirmation screen after assigning/reassigning a ticket |
| `lib/screens/super_admin_screen.dart` | 305 | 10,845 | Tenant company onboarding & activation toggle |
| `lib/screens/notifications_screen.dart` | 366 | 13,964 | Unread notifications inbox, mark read / mark all read, deep link to ticket |
| `lib/screens/unauthorized_screen.dart` | 98 | 3,582 | 403 Access Denied screen |
| `lib/widgets/app_shell.dart` | 434 | 15,270 | Shared AppBar, notification badge, account menu, navigation drawer |
| `lib/widgets/grievance_card.dart` | 297 | 11,060 | `GrievanceCard`, `KpiStatCard`, `formatDisplayDate` |
| `lib/widgets/grievance_chat_sheet.dart` | 956 | 33,030 | Group-chat style bottom sheet for replies/internal notes, 8s polling, TTS |
| `lib/widgets/status_badges.dart` | 202 | 5,121 | `StatusPill`, priority/status/active badges, `AlertBanner` |
| `lib/widgets/animated_entrance.dart` | 134 | 3,326 | `StaggeredFadeSlide`, `ScaleTap`, `AnimatedCounter` |

---

## 3. Architecture & Runtime Flow

### Layering
```text
UI Screens & Widgets (lib/screens/, lib/widgets/)
        │  ref.watch / ref.read
        ▼
Riverpod Providers (lib/providers/app_providers.dart)
  - authStateProvider (AuthNotifier → AuthState)
  - unreadNotificationCountProvider (UnreadCountNotifier → int)
  - appRouterProvider (GoRouter)
  - service providers (auth, grievance, admin, superAdmin, notification)
        │
        ▼
Services (lib/services/*_service.dart)
        │
        ▼
ApiClient (lib/core/network/api_client.dart — Dio + Interceptors)
        │
        ├──► Backend REST API (http://192.168.8.28:8040/api/v1)
        └──► SecureSessionStorage (flutter_secure_storage)
```

### Session Lifecycle
1. `GmsMobileApp` watches `authStateProvider` and shows a centered loading spinner while `!authState.isInitialized`.
2. `AuthNotifier.initializeSession()` checks `storage.isTokenExpired()`:
   - If expired/missing → clears storage, routes to `/login`.
   - If valid → immediately hydrates `cachedUser` from secure storage, then refreshes via `GET /api/v1/auth/me`.
   - If `/auth/me` returns `401` or `403` → clears session and routes to `/login`.
   - On network/transient error → keeps `cachedUser` active.
3. `ApiClient` interceptor:
   - Attaches `Authorization: Bearer <token>` on all endpoints **except** `/auth/otp/*`, only if token is not expired.
   - On `401` from any endpoint except `/auth/otp/*` and `/auth/me` → clears session storage and invokes `forceLogout()`.
4. Storage keys:
   - `gms_auth_token`
   - `gms_auth_expires_at` (epoch ms: `now + expiresInMinutes * 60000`)
   - `gms_auth_user` (JSON string)

### Routing & RBAC (`lib/core/routing/app_router.dart`)
| Route | Allowed Roles | Screen |
|---|---|---|
| `/login` | Guest (auto-redirects authenticated users to `role.homeRoute`) | `LoginScreen` |
| `/employee` | `EMPLOYEE` | `EmployeeDashboardScreen` |
| `/employee/new` | `EMPLOYEE` | `SubmitGrievanceScreen` |
| `/employee/grievances/:id` | `EMPLOYEE` | `GrievanceDetailScreen(isAdminMode: false)` |
| `/admin` | `ADMIN`, `SUPER_ADMIN` | `AdminDashboardScreen` |
| `/admin/manage` | `ADMIN`, `SUPER_ADMIN` | `AdminManageScreen` |
| `/admin/grievances/:id` | `ADMIN`, `SUPER_ADMIN` | `GrievanceDetailScreen(isAdminMode: true)` |
| `/super-admin` | `SUPER_ADMIN` | `SuperAdminScreen` |
| `/notifications` | Any authenticated | `NotificationsScreen` |
| `/unauthorized` | Any authenticated | `UnauthorizedScreen` |

*Note*: `AssignmentConfirmationScreen` is pushed imperatively via `Navigator.of(context).push(...)` from `GrievanceDetailScreen`. `GrievanceChatSheet` is opened via `showModalBottomSheet(...)`.

---

## 4. Design System & Theme (`lib/core/theme/app_theme.dart`)

The implemented theme uses a custom **slate & glacier cyan** palette (updated from the original spec's `#2563eb` blue):

| Token | Hex | Role |
|---|---|---|
| `iceMist` | `#CBDCE8` | Soft highlight / disabled button background |
| `silverGray` | `#9D9DA1` | Neutral gray |
| `steelGray` | `#6D727F` | Secondary gray |
| `slateCharcoal` | `#4A5464` | `textMuted` |
| `deepSlate` | `#343A44` | `textSecondary` / `primaryHover` |
| `obsidian` | `#1C1F23` | `textPrimary` / ColorScheme `primary` |
| `glacierCyan` | `#75C2DB` | `primary` button fill / focus border / accents |
| `bgPage` | `#F3F7FA` | Scaffold background |
| `bgSurface` | `#FFFFFF` | Cards, inputs, app bar |
| `bgSubtle` | `#EAF1F6` | Subtle containers |
| `borderColor` | `#D5E1EA` | Borders & dividers |
| `success` / `successSoft` | `#15803D` / `#ECFDF5` | Resolved / Active |
| `warning` / `warningSoft` | `#B45309` / `#FFFBEB` | In Review / High / Warning |
| `danger` / `dangerSoft` | `#B91C1C` / `#FEF2F2` | Overdue / Urgent / Errors |

**Radii**: `sm = 14`, `md = 20`, `lg = 26`, `pill = 999` (buttons use `StadiumBorder`).  
**Page Transitions**: `CupertinoPageTransitionsBuilder` on both Android and iOS.

---

## 5. Complete API Endpoint Map

All paths are relative to `AppConfig.baseApiUrl` (`http://192.168.8.28:8040/api/v1`).

| Service | Method | Endpoint | Notes |
|---|---|---|---|
| `AuthService` | `POST` | `/auth/otp/request` | `{ identifier }` → `{ message, channel, expiresInMinutes }` |
| `AuthService` | `POST` | `/auth/otp/verify` | `{ identifier, otp }` → `{ token, tokenType, expiresInMinutes, user }` |
| `AuthService` | `GET` | `/auth/me` | Returns `AuthUser` |
| `GrievanceService` | `GET` | `/departments` | Filtered client-side to `isActive == true` |
| `GrievanceService` | `GET` | `/categories` | Filtered client-side to `isActive == true` |
| `GrievanceService` | `GET` | `/grievances/my` | Employee's own grievances |
| `GrievanceService` | `GET` | `/grievances/:id` | Ticket detail with `attachments` and `replies` |
| `GrievanceService` | `POST` | `/grievances` | Create ticket (`categoryId`, `departmentId`, `title`, `description`, `isAnonymous`, `language`, `priority`) |
| `GrievanceService` | `POST` | `/grievances/:id/attachments` | Multipart upload (`file`, max 10 MB) |
| `GrievanceService` | `GET` | `/grievances/:id/attachments/:attachmentId` | Binary download to temp dir (`gms_<gId>_<aId>_<name>`) |
| `GrievanceService` | `POST` | `/grievances/:id/replies` | `{ message, isInternalNote }` |
| `AdminService` | `GET` | `/admin/dashboard` | 7 KPI stats (`total`, `submitted`, `inReview`, `inProgress`, `pending`, `overdue`, `resolved`) |
| `AdminService` | `GET` | `/admin/grievances` | Query params: `status`, `categoryId`, `departmentId`, `overdueOnly` |
| `AdminService` | `PATCH` | `/admin/grievances/:id/assign` | `{ departmentId, assignedToUserId }` |
| `AdminService` | `PATCH` | `/admin/grievances/:id/status` | `{ status, slaDueAt? }` |
| `AdminService` | `GET` | `/admin/departments` | List all departments |
| `AdminService` | `POST` | `/admin/departments` | `{ name }` |
| `AdminService` | `PATCH` | `/admin/departments/:id/status` | `{ isActive }` |
| `AdminService` | `GET` | `/admin/categories` | List all categories |
| `AdminService` | `POST` | `/admin/categories` | `{ name, defaultSlaHours }` |
| `AdminService` | `PATCH` | `/admin/categories/:id/status` | `{ isActive }` |
| `AdminService` | `GET` | `/admin/users` | List all employees & admins |
| `AdminService` | `POST` | `/admin/users` | `{ fullName, email, mobile, role, departmentId? }` |
| `AdminService` | `PATCH` | `/admin/users/:id/status` | `{ isActive }` |
| `NotificationService` | `GET` | `/notifications` | Query param: `unreadOnly` (screen calls with `true`) |
| `NotificationService` | `GET` | `/notifications/unread-count` | Returns `{ unreadCount }` |
| `NotificationService` | `PATCH` | `/notifications/:id/read` | Mark single notification read |
| `NotificationService` | `PATCH` | `/notifications/read-all` | Returns `{ updated }` |
| `SuperAdminService` | `GET` | `/super-admin/companies` | List all tenant companies |
| `SuperAdminService` | `POST` | `/super-admin/companies` | `{ name, code, planType, maxEmployees }` |
| `SuperAdminService` | `PATCH` | `/super-admin/companies/:id/status` | `{ isActive }` |

### Auth OTP Error Handling (`ApiException.fromDioException`)
| Status | Behavior |
|---|---|
| `0` / Network / Timeout | `Unable to reach the server. Check that the backend is running at <apiBaseUrl>.` |
| `400` | `Please check your input and try again.` |
| `401` | `Invalid OTP. Please verify the 6-digit code and try again.` |
| `403` | `Your account or company is currently inactive. Please contact support.` |
| `404` | `No registered user found for that mobile number or email.` |
| `423` | `Account is temporarily locked for 15 minutes due to multiple failed attempts.` (`isLocked: true`) |
| `429` | `Too many requests. Maximum 3 OTP resends per hour or IP rate limit reached.` (`isRateLimited: true`) |

---

## 6. Pre-Seeded Test Accounts (Dev / QA)

From `MOBILE_REPLICA_SPEC.md` and `lib/screens/login_screen.dart`:
- **Employee**: `9876543210` (`rahul.employee@democorp.in`)
- **HR Admin**: `9876543211` (`hr.admin@democorp.in`)
- **Super Admin**: `9999999999` (`superadmin@grievance.in`)

---

## 7. Divergences Between Current Code & `MOBILE_REPLICA_SPEC.md`

1. **Branding text updated**: `LoginScreen` title is now `'Grievance & Resolution Portal'` (subtitle `'Confidential workplace support & transparent tracking'`), whereas `MOBILE_REPLICA_SPEC.md` and `test/widget_test.dart` still reference `'Grievance Portal'`.
2. **Theme palette redesigned**: Implemented custom `iceMist` / `glacierCyan` / `obsidian` palette with pill buttons and larger radii instead of `#2563eb` blue and 6/10/14px radii.
3. **New features added beyond original spec**:
   - **Notifications system** (`NotificationsScreen`, `NotificationService`, `NotificationType`, `unreadNotificationCountProvider`, bell badge in `AppShell`).
   - **Group-chat discussion sheet** (`GrievanceChatSheet`) with 8-second silent polling, internal note mode toggle, date chips, and per-reply TTS.
   - **Assignment confirmation screen** (`AssignmentConfirmationScreen`).
   - **Motion primitives** (`StaggeredFadeSlide`, `ScaleTap`, `AnimatedCounter`).
4. **Super Admin company payload evolved**: Code sends `{ name, code, planType, maxEmployees }` (`code` required, `planType`: `STARTER` | `GROWTH`, `maxEmployees >= 1`), whereas the spec mentions optional `code` and `domain`.
5. **Unregistered shader**: `shaders/liquid_glass.frag` exists in the repo but is not declared under `flutter.shaders` in `pubspec.yaml` and is unused in `lib/`.

---

## 8. Diagnostic & Project Logs (Captured `2026-12-21`)

### 8.1 Git Status & Repository Health
```text
$ git status
fatal: bad object HEAD

$ git log -n 30 --oneline --decorate
fatal: bad object HEAD

$ git branch -a
  CVPS
* CVPS8
  main

$ git show-ref
fatal: git show-ref: bad ref refs/heads/CVPS (f1f30495ade857df3db0df1d50f5afd7d1010647)

$ git log main -n 15 --oneline --decorate
fatal: bad object main

$ git log CVPS -n 15 --oneline --decorate
fatal: bad object CVPS
```
> **Warning**: The local `.git` repository currently has corrupted/missing objects (`HEAD`, `main`, `CVPS`). Avoid destructive git commands until backed up/repaired.

### 8.2 Static Analysis (`flutter analyze --no-pub`)
```text
Duration: 42s
Exit code: 0

Analyzing GS_MOBILE...
No issues found! (ran in 37.7s)
```

### 8.3 Test Execution (`flutter test --no-pub`)
```text
Duration: 16s
Exit code: 1

00:00 +0: loading E:/GS/GS_MOBILE/test/widget_test.dart
00:00 +0: AuthUser serializes and deserializes with UserRole [PASS]
00:00 +1: Grievance model handles anonymous submitter and attachments [PASS]
00:00 +2: AppNotification parses NotificationType and read state [PASS]
00:00 +3: LoginScreen renders branding and pre-seeded test accounts [FAIL]

══╡ EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK ╞════════════════════════════════════════════════════
Expected: exactly one matching candidate
  Actual: _TextWidgetFinder:<Found 0 widgets with text "Grievance Portal": []>
   Which: means none were found but one was expected
At: file:///E:/GS/GS_MOBILE/test/widget_test.dart:128:5

Result: 3 passed, 1 failed.
```
**Root cause**: `lib/screens/login_screen.dart:314` renders `'Grievance & Resolution Portal'`, while `test/widget_test.dart:128` asserts `'Grievance Portal'`.

### 8.4 Platform Configuration Findings
- **`android/app/src/main/AndroidManifest.xml`**:
  - Has `android.permission.INTERNET`, `android:usesCleartextTraffic="true"`, `android:enableOnBackInvokedCallback="true"`, `android:label="HEG"`.
  - **Missing**: `<uses-permission android:name="android.permission.RECORD_AUDIO" />` (required for `speech_to_text` voice dictation on Android).
- **`android/app/build.gradle.kts`**:
  - `compileSdk`/`minSdk`/`targetSdk` inherited from `flutter.*`.
  - Java/Kotlin target: `17`.
  - Release build enables `isMinifyEnabled = true` and `isShrinkResources = true`, using `debug` signing config (placeholder).
  - `applicationId` / `namespace` still `com.example.flutter_demo_app`.
- **`ios/Runner/Info.plist`**:
  - `CFBundleDisplayName` is still `Flutter Demo App`; `CFBundleName` is still `flutter_demo_app`.
  - **Missing**: `NSMicrophoneUsageDescription` and `NSSpeechRecognitionUsageDescription` (required for `speech_to_text` on iOS).

---

## 9. Known Issues & Recommended Next Actions

1. **Fix failing widget test**: Update `test/widget_test.dart:128` from `'Grievance Portal'` to `'Grievance & Resolution Portal'` (or revert the UI title if `'Grievance Portal'` is preferred).
2. **Add voice permissions**:
   - Android: add `RECORD_AUDIO` permission to `android/app/src/main/AndroidManifest.xml`.
   - iOS: add `NSMicrophoneUsageDescription` and `NSSpeechRecognitionUsageDescription` to `ios/Runner/Info.plist`.
3. **Repair/inspect `.git` repository**: Investigate missing objects (`refs/heads/CVPS`, `main`, `HEAD`) before committing or branching.
4. **Clean up app identifiers before release**: Replace `com.example.flutter_demo_app` / `Flutter Demo App` and configure proper release signing in `android/app/build.gradle.kts`.
5. **Decide on `shaders/liquid_glass.frag`**: Either register it under `flutter.shaders` in `pubspec.yaml` and wire it into the UI, or remove it if unused.
6. **Keep `MOBILE_REPLICA_SPEC.md` in sync**: Document the new Notifications module, `GrievanceChatSheet`, `AssignmentConfirmationScreen`, updated theme palette, and updated Super Admin company creation fields.

---

## 10. Task & Change Log (`2026-12-21`)

### 10.1 Intro & System-Synced OTP Auth Flow
- Built animated `IntroScreen` (`/intro`) with `IntroSilk`, `GmsBrandMark`, and `IntroTrailingPanel`, plus `CustomTransitionPage` + `Hero('gms_brand_mark')` transition into `LoginScreen`.
- Centered the phone input on `LoginScreen` with smooth keyboard slide-up (`OtpDarkDurations.keyboardSlide`), and unified `OtpDarkColors` / `OtpDarkTheme` with `AppColors` (`obsidian`, `deepSlate`, `slateCharcoal`, `steelGray`, `silverGray`, `iceMist`, `glacierCyan`).

### 10.2 `GrievanceCard` & `StatusPill` Overflow Fix
- Replaced the rigid header `Row` in `lib/widgets/grievance_card.dart` with `Wrap(spacing: 6, runSpacing: 6)` and wrapped `StatusPill` text in `Flexible` + `TextOverflow.ellipsis` in `lib/widgets/status_badges.dart`.
- Added regression test `GrievanceCard does not overflow when all badges are present` in `test/widget_test.dart`.

### 10.3 UI & Color Palette Documentation
- Created `UI_AND_COLOR_GUIDE.md` as the authoritative reference for the 7-color palette, light/dark theme tokens, radii, shadows, typography, component specs, and motion timings.

### 10.4 App Logo & Rename to `GMS`
- Cropped `assets/GMS_LOGO.png` into square `assets/gms_app_icon.png` (`1024×1024`) and generated all Android (`mipmap-*`, `drawable-*`, `ic_launcher_background: #1C1F23`), iOS (`AppIcon.appiconset`), and Web (`favicon.png`, `web/icons/*`) icons.
- Renamed the app to `GMS` in `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`, `web/index.html`, `web/manifest.json`, and `lib/main.dart`.
- Registered `assets/gms_app_icon.png` and `assets/GMS_LOGO.png` in `pubspec.yaml` and wired the icon into `AppShell`.

### 10.5 Submit Grievance Form Updates
- Updated `lib/screens/submit_grievance_screen.dart` so **Department** defaults to **HR** from `GET /api/v1/departments` as a read-only field (no dropdown), while still sending its `id` as `departmentId`.
- Renamed the `"Title *"` field label, placeholder, and validation messages to `"Subject *"` while keeping the `title` API payload key unchanged.

### 10.6 Bilingual English / हिन्दी Support (`l10n`)
- Enabled `flutter_localizations` + `generate: true` in `pubspec.yaml` (`intl: ^0.20.2`), added `l10n.yaml`, and created `lib/l10n/app_en.arb` and `lib/l10n/app_hi.arb`.
- Added `localeProvider` (`LocaleNotifier`) in `lib/providers/app_providers.dart` with persistence in `SecureSessionStorage` and `Accept-Language` header injection in `ApiClient`.
- Added `LanguageTogglePill` (`EN | हिं`) to `IntroScreen`, `LoginScreen`, and `AppShell`, localized onboarding/auth/employee/notification/card UIs, and defaulted voice dictation to `hi-IN` when Hindi is active.

### 10.7 Employee Home Page vs. Grievances List Split & AppBar Fix
- Streamlined `EmployeeDashboardScreen` (`/employee`) into a clean KPI Home Page (Hero greeting card + 2×2 KPI grid + **My Grievances** redirect card). Tapping any KPI card redirects to `/employee/grievances?filter=ALL|ACTIVE|URGENT|RESOLVED`.
- Created `EmployeeGrievancesScreen` (`lib/screens/employee_grievances_screen.dart`) with search, scope chips, priority chips, and pull-to-refresh, registered at `/employee/grievances` in `lib/core/routing/app_router.dart`.
- Compacted `AppShell` header (`30×30` rounded app icon + tight action buttons) so page titles no longer truncate.

### 10.9 Glacier Blue Theme with Background Gradients (`assets/COLOR/Glacier_blue.jpg`)
- Replaced Olive Luxe with the unified **Glacier Blue** palette (`#0A1F44`, `#0D3E7C`, `#1579E6`, `#5BAFF9`, `#B9DEFF`, `#EAF6FF`) and cool emerald-teal semantic success (`#0F766E` / `#14B8A6` / `#99F6E4` / `#F0FDFA`) in `lib/core/theme/app_theme.dart`.
- Added `AppGradients` (`lightPageBackground`, `darkHeroCard`, `darkAuthBackground`) and wired background gradients into `AppShell`, `OtpDarkTheme`, `IntroSilk`, `EmployeeDashboardScreen`, and `AssignmentConfirmationScreen`.
- Updated `UI_AND_COLOR_GUIDE.md`.

### 10.10 Real-Time WebSocket (STOMP) Push Notifications
- Added `stomp_dart_client` (`^3.0.1`) to `pubspec.yaml` and `AppConfig.wsUrl` (`ws://<host>:8040/ws` / `wss://.../ws`) in `lib/core/config/app_config.dart`.
- Updated `AppNotification.fromJson` to parse `eventType` (with fallback to `type`) matching the backend `NotificationDto`.
- Created `lib/services/websocket_service.dart` with `Authorization: Bearer <JWT>` STOMP connect header (no query token), 10s incoming/outgoing heartbeats, server-push-only subscriptions (`/user/queue/notifications`, `/user/queue/unread-count`, and admin-only `/topic/companies.<companyId>.dashboard`), and `2s → 5s → 10s` reconnect backoff.
- Wired `webSocketServiceProvider` lifecycle into `AuthNotifier` (connect on init/login/refresh, disconnect on logout, refresh unread count & views on every `onConnect`).
- Subscribed `NotificationsScreen` (with `id`-based deduplication + reconnect sync) and `AdminDashboardScreen` (live refresh on dashboard ping + reconnect sync).

### 10.11 Post-Login UI & Order-Tracking Redesign (Login Flow Untouched)
- Added catchy 4-stage status palette (`stageReceived` `#4F46E5`, `stageReview` `#F59E0B`, `stageProgress` `#1579E6`, `stageResolved` `#10B981`, `stageOverdue` `#DC2626`) in `lib/core/theme/app_theme.dart` and updated `status_badges.dart`.
- Created `lib/widgets/grievance_progress_tracker.dart` (`GrievanceProgressTracker.compact` + `GrievanceVerticalTimeline` with subtle active pulse and Hindi/English copy).
- Added 3-tab Employee bottom navigation bar (**Home / Track / Updates**) in `AppShell`, Live Tracking Spotlight + catchy KPIs on `EmployeeDashboardScreen`, compact progress bars on `GrievanceCard`, vertical timeline on `GrievanceDetailScreen`, and converted `SubmitGrievanceScreen` into a 3-step guided wizard.
- Full redesign details documented in `REDESIGN_LOG.md`.

### 10.12 Assigned Tickets Locked as Read-Only
- Updated `GrievanceDetailScreen` (`lib/screens/grievance_detail_screen.dart`) with `_isTicketReadOnly` (`_isTicketAssigned || status == 'CLOSED' || status == 'RESOLVED'`).
- Once a ticket is assigned, `Admin Controls` displays a locked **Closed · Read-Only** summary card (Assigned To, Department, SLA Due) with no reassignment, SLA edit, or status-change buttons, and `_assignTicket()` guards against mutations.
- Shortened the unassigned action button label to `Resolve` (`maxLines: 1`) so it fits cleanly beside `Save SLA` without wrapping.

### 10.13 Unified Role-Aware `GrievancesListScreen` (`/grievances`)
- Replaced separate employee/admin list views with **one shared, role-aware screen**: `lib/screens/grievances_list_screen.dart` (`/grievances?filter=...`).
- Removed the duplicate `lib/screens/employee_grievances_screen.dart` (kept `/employee/grievances` redirecting to `/grievances` for backwards compatibility).
- Streamlined `AdminDashboardScreen` (`/admin`) into a clean 7-KPI dashboard matching `EmployeeDashboardScreen`—tapping any KPI or the Queue card opens the shared `/grievances?filter=...` screen with live WebSocket refresh.

### 10.14 Role- & User-Scoped Notification Guards
- Added optional `recipientUserId` & `targetRole` parsing and `isVisibleFor(AuthUser user)` in `lib/models/notification_models.dart` (also hides untargeted `SLA_WARNING`/`SLA_OVERDUE` alerts from employees).
- Guarded `WebSocketService` callbacks (`/user/queue/notifications`, `/user/queue/unread-count`) against stale frames after disconnect or account switch.
- Updated `NotificationsScreen` to discard stale in-flight REST responses, wipe and reload immediately on account switch (`user?.id` change), and filter displayed notifications with `isVisibleFor(user)`.
- Added unit test `AppNotification enforces role and recipient scoping` in `test/widget_test.dart`.

### 10.15 Split Assignment Lock vs. Resolution Lock
- Updated `GrievanceDetailScreen` (`lib/screens/grievance_detail_screen.dart`) so assigning a ticket locks only the **Assign Ticket** section (read-only `Assigned To` & `Department` + `Locked` badge), while keeping **SLA & Resolution** (`Save SLA` and **`Resolve`**) active for open tickets.
- The entire **Admin Controls** card locks to **`Closed · Read-Only`** once status becomes `RESOLVED` or `CLOSED`.

### 10.16 VPMS Auto-Verify Login Error Handling (`404` & `409` + 10-Digit Check)
- Updated `ApiException.fromDioException` in `lib/core/network/api_client.dart` to pass through the backend's `message` field directly for both `404` and `409` during OTP auth flows (with matching fallback messages if absent).
- Added a clean 10-digit mobile validation check (while still allowing email addresses) in `GmsOtpAuthDelegate.sendCode` (`lib/services/otp_auth_delegate.dart`).
- Added unit test `ApiException preserves backend message for OTP 404 and 409` in `test/widget_test.dart`.

### 10.17 Mandatory Resolution Remark Popup
- Tapping **Resolve** in `GrievanceDetailScreen` (`lib/screens/grievance_detail_screen.dart`) now opens a mandatory **Resolve Grievance** dialog requiring a non-empty remark.
- On confirmation, the remark is saved as a public reply (`Resolution Remark: ...`) via `addReply(...)` and the status is updated to `RESOLVED` via `updateGrievanceStatus(...)`.

### 10.18 Detailed Vertical Tracker (Dates, Officer/Dept & Public Remarks)
- Upgraded `GrievanceVerticalTimeline` (`lib/widgets/grievance_progress_tracker.dart`) so every stage displays crisp **date/time chips**, **department/officer chips**, and a highlighted **remark card** (including the stripped `Resolution Remark` on **Resolved** and the latest public update on **Working On It**).
- Strictly excludes internal admin notes (`isInternalNote == true`) from the tracker.
- Added widget test `GrievanceVerticalTimeline displays dates, actors, and remark` in `test/widget_test.dart`.

### 10.19 Restrict Assignee Dropdown to Admin / Super Admin Only
- Fixed `GrievanceDetailScreen` (`lib/screens/grievance_detail_screen.dart`) so the **Assignee** dropdown filters out `EMPLOYEE` accounts and only lists active `ADMIN` and `SUPER_ADMIN` users.

### 10.20 Backend Workflow Updates (6-Point Rollout)
1. **Refresh Tokens & Persistent Session**: Added `refreshToken` & `refreshExpiresInDays` to `OtpVerifyResponse`, secure storage keys (`gms_auth_refresh_token`, `gms_auth_refresh_expires_at`), single-flight silent refresh in `ApiClient` (proactive + 401 retry), WebSocket reconnect via `onTokenRefreshed`, and `POST /api/v1/auth/logout` revocation on logout.
2. **Resolved/Closed Grievances Locked**: Updated `GrievanceChatSheet` to replace the reply input bar with the closed notice when `RESOLVED`/`CLOSED`, and aligned the read-only message on `GrievanceDetailScreen`.
3. **Mandatory `resolutionNote` on Resolve**: Updated `AdminService.updateGrievanceStatus(...)` and `GrievanceDetailScreen._promptResolveWithRemark()` to send `resolutionNote` directly in `PATCH /api/v1/admin/grievances/{id}/status` (removed the duplicate separate `addReply` call).
4. **Category-Specific Handlers**: Added `getCategoryHandlers`, `addCategoryHandler`, and `removeCategoryHandler` in `AdminService`, and populated the Assign/Reassign dropdown on `GrievanceDetailScreen` from `GET /api/v1/admin/categories/{categoryId}/handlers` when `categoryId` is present.
5. **Reassign Handler with Reason**: Added optional `reassignmentReason` to `AdminService.assignGrievance(...)` and enabled an inline **Reassign** form (hidden once `RESOLVED`/`CLOSED`) on `GrievanceDetailScreen`.
6. **HR-Only Notifications**: Server-side change; existing client scoping preserved.

### 10.21 Restrict SLA & Resolution Controls to Assigned Handler Only
- Added `_isCurrentUserAssignedHandler` check (`grievance.assignedToUserId == currentUser.id`) in `GrievanceDetailScreen` (`lib/screens/grievance_detail_screen.dart`).
- Hid the **SLA & Resolution** card (**SLA Deadline**, **Save SLA**, **Resolve**) for all non-assigned users (showing a read-only lock notice instead) and guarded `_promptResolveWithRemark()` and `_submitStatusOrSla()` against unauthorized calls.

### 10.22 Split SLA & Resolve Authorization
- **SLA Deadline & Save SLA**: Authorized for `ADMIN` / `SUPER_ADMIN` (`_isCurrentUserAdmin`).
- **Resolve**: Authorized **only** for the assigned handler (`grievance.assignedToUserId == currentUser.id`, `_isCurrentUserAssignedHandler`).
- Non-assigned admins can update SLA and see a lock note explaining only the assigned handler can resolve.

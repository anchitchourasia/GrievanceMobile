# Grievance Management System (HEG) — Mobile Replica Specification

> **Purpose**: Complete functional, API, state, validation, and UI/UX specification extracted from the Angular Web application (`grievance-system-web`) so the **Mobile UI** can be built as a 1:1 behavioral and visual replica.

---

## 1. Environment & Backend Configuration

- **API Base URL**: `http://192.168.8.28:8040`
  *(Note: Previously `http://localhost:8080`, then `8040`; use configurable environment/base URL in mobile so it can target LAN/staging/prod easily.)*
- **API Prefix**: `/api/v1`
- **Auth Mechanism**: Passwordless OTP → JWT Bearer Token (`Authorization: Bearer <token>`)
- **Multi-Tenancy**: User belongs to a `companyId` / `companyName` returned in `AuthUser`.

---

## 2. Design System & Visual Tokens

Replicate the clean, slate-and-blue enterprise palette from `src/styles.scss`:

| Token | Hex / Value | Usage |
|---|---|---|
| `--bg-page` | `#f4f6f9` | App background |
| `--bg-surface` | `#ffffff` | Cards, modals, sheets, inputs |
| `--bg-subtle` | `#f8fafc` | Secondary containers, dashed/empty cards |
| `--text-primary` | `#0f172a` | Headings, primary labels |
| `--text-secondary` | `#475569` | Body copy, subtitles |
| `--text-muted` | `#64748b` | Captions, metadata, hints |
| `--border-color` | `#e2e8f0` | Card borders, dividers, input borders |
| `--border-focus` / `--primary` | `#2563eb` | Primary buttons, active tabs, links, focus ring |
| `--primary-hover` | `#1d4ed8` | Pressed/active primary state |
| `--primary-soft` | `#eff6ff` | Soft info badges, eyebrow pills |
| `--success` | `#16a34a` | Active pills, resolved stats |
| `--success-soft` | `#f0fdf4` | Success alert/pill background |
| `--warning` | `#d97706` | Pending/High/Urgent warning text |
| `--warning-soft` | `#fffbeb` | Warning alert/rate-limit background |
| `--danger` | `#dc2626` | Overdue, Inactive, Error text |
| `--danger-soft` | `#fef2f2` | Error alert, inactive pill background |
| `--radius-sm` | `6px` | Buttons, inputs |
| `--radius-md` | `10px` | Cards, alerts |
| `--radius-lg` | `14px` | Auth card, modals |

**Typography**: `Inter` / system sans-serif (`Roboto` on Android, `SF Pro` on iOS).

---

## 3. Roles & Navigation Architecture

### User Roles (`UserRole`)
1. `EMPLOYEE` → Home screen: **Employee Portal** (`/employee`)
2. `ADMIN` (labeled `HR Admin`) → Home screen: **Admin Queue** (`/admin`)
3. `SUPER_ADMIN` (labeled `Super Admin`) → Home screen: **Super Admin Console** (`/super-admin`)

### Role Access Matrix
| Screen / Route | Allowed Roles | Notes |
|---|---|---|
| Login (`/login`) | Unauthenticated (Guest) | If already authenticated, auto-redirect to role home |
| Employee Dashboard (`/employee`) | `EMPLOYEE` | List own grievances, stats, search & priority filter |
| Submit Grievance (`/employee/new`) | `EMPLOYEE` | Create ticket + optional attachment + voice dictation |
| Employee Grievance Detail (`/employee/grievances/:id`) | `EMPLOYEE` | View ticket, TTS listen, upload/download attachment, reply |
| Admin Dashboard (`/admin`) | `ADMIN`, `SUPER_ADMIN` | 7 KPI cards, multi-filter queue |
| Admin Master Data (`/admin/manage`) | `ADMIN`, `SUPER_ADMIN` | Tabs: Departments, Categories, Employees & Admins |
| Admin Grievance Detail (`/admin/grievances/:id`) | `ADMIN`, `SUPER_ADMIN` | Same as detail + Assign Ticket, Update Status/SLA, Internal Notes |
| Super Admin Console (`/super-admin`) | `SUPER_ADMIN` | List/create/toggle tenant Companies + link to Admin Portal |
| Unauthorized (`/unauthorized`) | Any authenticated | 403 screen with "Go to My Dashboard" & "Sign Out" |

---

## 4. Authentication & Session Management

### 4.1 Local Session Storage
Persist in secure mobile storage (e.g., SecureStore / Keychain / EncryptedSharedPreferences):
- `gms_auth_token` (JWT string)
- `gms_auth_expires_at` (epoch ms: `Date.now() + expiresInMinutes * 60_000`)
- `gms_auth_user` (JSON-serialized `AuthUser`)

### 4.2 Interceptor & Auto-Logout Rules
- Attach `Authorization: Bearer <token>` to all requests **except** `/api/v1/auth/otp/*`.
- Before attaching token, verify `!isTokenExpired()` (`Date.now() >= expiresAt`).
- On `401 Unauthorized` from any non-OTP, non-`/api/v1/auth/me` endpoint: clear session and navigate to **Login**.
- On app launch (`initializeSession`): if token exists and not expired, call `GET /api/v1/auth/me` to refresh user profile; if `401`/`403`, clear session and go to Login.

### 4.3 Auth Endpoints & Payloads
- **Request OTP**: `POST /api/v1/auth/otp/request`
  - Request: `{ "identifier": string }` (trimmed 10–15 digit mobile `+?\d{10,15}` or email)
  - Response: `{ "message": string, "channel": "SMS" | "EMAIL" | string, "expiresInMinutes": number }`
- **Verify OTP**: `POST /api/v1/auth/otp/verify`
  - Request: `{ "identifier": string, "otp": string }` (6 digits)
  - Response: `{ "token": string, "tokenType": string, "expiresInMinutes": number, "user": AuthUser }`
- **Current User**: `GET /api/v1/auth/me`
  - Response (`AuthUser`):
    ```json
    {
      "id": 1,
      "companyId": 1,
      "companyName": "Demo Corp",
      "fullName": "Rahul",
      "email": "rahul.employee@democorp.in",
      "mobile": "9876543210",
      "role": "EMPLOYEE",
      "department": "Operations"
    }
    ```

### 4.4 Auth Error Handling
| HTTP Status | Meaning & UI Message |
|---|---|
| `0` / Network | `Unable to reach the server. Check that the backend is running at <apiBaseUrl>.` |
| `400` | `Please check your input and try again.` |
| `401` | `Invalid OTP. Please verify the 6-digit code and try again.` |
| `403` | `Your account or company is currently inactive. Please contact support.` |
| `404` | `No registered user found for that mobile number or email.` |
| `423` | `Account is temporarily locked for 15 minutes due to multiple failed attempts.` (Show locked alert style) |
| `429` | `Too many requests. Maximum 3 OTP resends per hour or IP rate limit reached.` (Show warning alert style) |

---

## 5. Screen-by-Screen Mobile Replica Specification

### Screen 1: Login (`/login`)
- **Branding**: `GMS` badge, Title `Grievance Portal`, Subtitle `Multi-Tenant Workplace Grievance Management`.
- **Step 1 — Identifier**:
  - Input: `Mobile Number or Email` (validated: email regex OR `^\+?\d{10,15}$`).
  - Button: `Send One-Time Password` (disabled while loading).
  - **Pre-seeded Test Accounts** (collapsible helper panel for dev/QA):
    - Employee: `9876543210` (`rahul.employee@democorp.in`)
    - HR Admin: `9876543211` (`hr.admin@democorp.in`)
    - Super Admin: `9999999999` (`superadmin@grievance.in`)
    - Tapping a chip auto-fills the identifier.
- **Step 2 — 6-Digit OTP**:
  - Info banner showing `res.message`, `Code sent via <channel> to <identifier>`, and live countdown pill (`Expires in MM:SS` or `Expired`).
  - 6 individual numeric OTP boxes (auto-advance on input, backspace moves to previous box, paste fills all 6 digits).
  - Security note: *"3 failed attempts will lock the account for 15 minutes. Max 3 resends per hour."*
  - Button: `Verify & Sign In` (disabled if `< 6` digits or expired or loading).
  - Actions: `← Change Mobile / Email` and `Resend OTP` (30-second cooldown timer: `Resend OTP in Xs`).

---

### Global App Shell (Header / Drawer / Top Bar)
Present on all authenticated screens:
- Brand: `GMS` + `Grievance Management System` + `user.companyName`
- User info: `user.fullName`, `user.department · roleLabel`, `user.role` badge
- Action 1: **Verify Session** (`GET /api/v1/auth/me` — shows brief `"Session verified"` feedback)
- Action 2: **Sign Out** (clears session → Login)

---

### Screen 2: Employee Dashboard (`/employee`)
- **Header**: `Employee Portal` / `My Grievances`, user subtitle (`fullName · companyName (department)`), **Refresh** button, **+ Submit Grievance** CTA.
- **Summary Stats (4 KPI cards)** computed client-side from `GET /api/v1/grievances/my`:
  1. `Total Submitted`
  2. `Active / Open` (status not in `RESOLVED`, `CLOSED`)
  3. `High / Urgent` (`priority === 'URGENT' || priority === 'HIGH'`)
  4. `Resolved / Closed`
- **Toolbar**:
  - Search input (matches `title`, `description`, `ticketNumber`, `categoryName`, `departmentName` — case-insensitive).
  - Priority dropdown: `All Priorities`, `Low (LOW)`, `Medium (MEDIUM)`, `High (HIGH)`, `Urgent (URGENT)`.
- **Grievance List Cards**:
  - Displays `ticketNumber` (fallback `#id`), `title`, badges (`Anonymous` if `isAnonymous`, `priority`, `status`), `description` preview, `categoryName · departmentName`, and `createdAt` date.
  - Tapping a card navigates to **Employee Grievance Detail** (`/employee/grievances/:id`).
  - Empty state: *"You haven't submitted any grievances yet."* with **Submit Your First Grievance** button.

---

### Screen 3: Submit New Grievance (`/employee/new`)
- **On Load**: Fetch `GET /api/v1/departments` and `GET /api/v1/categories` in parallel; filter to `isActive === true` and default-select the first active department & category.
- **Form Fields**:
  1. **Category** (dropdown of active categories; displays hint `Default SLA: <defaultSlaHours> hours` for selected category)
  2. **Department** (dropdown of active departments)
  3. **Priority** (`LOW`, `MEDIUM` [default], `HIGH`, `URGENT`)
  4. **Language** (`en-IN` = `English (India)` [default], `hi-IN` = `Hindi (हिन्दी)`)
  5. **Title** (required text input)
  6. **Description** (required multiline input) + **Voice Input (`en-IN` / `hi-IN`)** button:
     - Web uses `SpeechRecognition` / `webkitSpeechRecognition` with `lang = selectedLanguage`, `interimResults = false`.
     - **Mobile equivalent**: Native Speech-to-Text (`expo-speech-recognition` / `react-native-voice` / `speech_to_text`) configured with `en-IN` or `hi-IN`; appends recognized transcript to `description`.
  7. **Attachment (Optional, max 10 MB)**:
     - Client-side validation: `file.size <= 10 * 1024 * 1024` (`10 MB`), else show `"File \"<name>\" exceeds the 10 MB limit."`.
     - Shows selected filename + size in MB + `Remove` button.
  8. **Submit Anonymously** (`isAnonymous` boolean toggle):
     - Helper text: *"Your name and user ID will be hidden ("Anonymous") from HR Admins."*
- **Submission Flow**:
  1. `POST /api/v1/grievances` with `{ categoryId, departmentId, title, description, isAnonymous, language, priority }`.
  2. If a file is selected, chain `POST /api/v1/grievances/{created.id}/attachments` (multipart form field `file`).
  3. Navigate to `/employee/grievances/{created.id}`.

---

### Screen 4: Grievance Detail (`/employee/grievances/:id` & `/admin/grievances/:id`)
- **API**: `GET /api/v1/grievances/{id}`
- **Header**: Back button (`← Back to My Grievances` or `← Back to Admin Queue`), **Refresh** button.
- **Main Ticket Card**:
  - `ticketNumber` (or `#id`), `title`, badges (`Anonymous`, `priority`, `status`).
  - `description` + **Listen / Stop Audio** TTS button:
    - Web uses `window.speechSynthesis` with `utterance.lang = item.language || 'en-IN'`.
    - **Mobile equivalent**: Native Text-to-Speech (`expo-speech` / `flutter_tts`) using `en-IN` or `hi-IN`. Stop TTS on screen unmount.
  - Metadata grid: `Category`, `Department`, `Language`, `Submitted By` (`'Anonymous'` if `isAnonymous`, else `createdByName || 'Employee'`), `Created At`, `SLA Due`.
- **Admin Controls Section** *(visible only when opened in Admin mode by `ADMIN` or `SUPER_ADMIN`)*:
  - Loads active departments (`GET /api/v1/admin/departments`) and active users (`GET /api/v1/admin/users`).
  - **Assign Ticket**: Department picker + Assignee picker (`fullName (role)`) + **Assign** button → `PATCH /api/v1/admin/grievances/{id}/assign` (`{ departmentId, assignedToUserId }`).
  - **Update Status & SLA**: Status picker (`SUBMITTED`, `IN_REVIEW`, `IN_PROGRESS`, `RESOLVED`) + optional `slaDueAt` datetime picker (formatted `YYYY-MM-DDTHH:mm:ss`) + **Update** button → `PATCH /api/v1/admin/grievances/{id}/status` (`{ status, slaDueAt? }`).
- **Attachments Section**:
  - Upload button: `+ Upload File (max 10 MB)` → `POST /api/v1/grievances/{id}/attachments` (multipart `file`, ≤ 10 MB).
  - Attachment list: `originalFileName || fileName`, size in MB, and **Download** button → `GET /api/v1/grievances/{id}/attachments/{attachmentId}` (authenticated binary/blob download, saved/opened natively on mobile).
- **Replies Section**:
  - List of replies: `createdByName`, `Internal Note` badge (if `isInternalNote`), `createdAt`, **Listen / Stop** TTS button, `message`.
  - Reply form: multiline `Write a reply...` input + (if Admin mode) `Internal Note (hidden from employee)` checkbox + **Send Reply** button → `POST /api/v1/grievances/{id}/replies` (`{ message, isInternalNote }`).

---

### Screen 5: Admin Dashboard (`/admin`)
- **Access**: `ADMIN`, `SUPER_ADMIN`
- **Header**: `<companyName> — Grievance Queue`, **Refresh**, **Manage Departments, Categories & Users** (`/admin/manage`).
- **KPI Cards (7)** from `GET /api/v1/admin/dashboard`:
  - `total`, `submitted`, `inReview`, `inProgress`, `pending`, `overdue`, `resolved`
- **Filter Bar** calling `GET /api/v1/admin/grievances`:
  - `status`: `''` (All) or `SUBMITTED | IN_REVIEW | IN_PROGRESS | RESOLVED`
  - `categoryId`: dropdown of all categories
  - `departmentId`: dropdown of all departments
  - `overdueOnly`: boolean toggle
  - `Apply` & `Reset` actions
- **Queue List/Table**: Tapping a grievance navigates to `/admin/grievances/:id`.

---

### Screen 6: Admin Master Data & Users (`/admin/manage`)
- **Access**: `ADMIN`, `SUPER_ADMIN`
- **3 Tabs**:
  1. **Departments**: List all (`GET /api/v1/admin/departments`), create (`POST /api/v1/admin/departments` `{ name }`), activate/deactivate (`PATCH /api/v1/admin/departments/{id}/status` `{ isActive }`).
  2. **Categories**: List all (`GET /api/v1/admin/categories`), create (`POST /api/v1/admin/categories` `{ name, defaultSlaHours }`), activate/deactivate (`PATCH /api/v1/admin/categories/{id}/status` `{ isActive }`).
  3. **Employees & Admins**: List all (`GET /api/v1/admin/users`), create (`POST /api/v1/admin/users` `{ fullName, email, mobile, role: 'EMPLOYEE' | 'ADMIN', departmentId? }`), activate/deactivate (`PATCH /api/v1/admin/users/{id}/status` `{ isActive }`).

---

### Screen 7: Super Admin Console (`/super-admin`)
- **Access**: `SUPER_ADMIN`
- **Header**: `Platform Governance` / `Super Admin — Tenant Companies`, **Refresh**, **Open Admin Portal →** (`/admin`).
- **Onboard New Company Form**: `name` (required), `code` (optional), `domain` (optional) → `POST /api/v1/super-admin/companies`.
- **Company List**: From `GET /api/v1/super-admin/companies`; shows `name`, `code`, `domain`, `Active`/`Inactive` pill, and **Activate / Deactivate** button (`PATCH /api/v1/super-admin/companies/{id}/status` `{ isActive }`).

---

## 6. Mobile Implementation Notes (Web-to-Mobile Mapping)

| Web Feature | Mobile Equivalent |
|---|---|
| `localStorage` | `expo-secure-store` / `flutter_secure_storage` / EncryptedSharedPreferences |
| `Blob` + `<a download>` | Authenticated file download (`FileSystem.downloadAsync` / `dio` + `Share` or native viewer) with `Authorization: Bearer <token>` header |
| `<input type="file">` | Document/Image picker (`expo-document-picker` / `file_picker`) with 10 MB size check before upload |
| `SpeechRecognition` (`en-IN` / `hi-IN`) | Native STT (`expo-speech-recognition` / `speech_to_text`) with mic permission prompt |
| `window.speechSynthesis` (`en-IN` / `hi-IN`) | Native TTS (`expo-speech` / `flutter_tts`) |
| `<input type="datetime-local">` | Native DateTimePicker formatted to `YYYY-MM-DDTHH:mm:ss` |
| Desktop Tables | Responsive mobile cards with tap-to-open detail |

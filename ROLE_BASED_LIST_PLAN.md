# Role-Based Grievance List Visibility — Flagged Plan

> **Status**: Flagged for later implementation  
> **Date**: `2026-12-23`  
> **Scope**: Remove `SUPER_ADMIN` from active workflow; scope grievance list visibility for **HR Admin**, **Assigned Person (Handler)**, and **Employee**.

---

## 1. Requirement Summary

- **No `SUPER_ADMIN`** in the active workflow.
- **HR Admin** sees **all** grievances present in the list (unassigned and assigned to anyone).
- **Assigned Person (Handler)**: once an admin assigns a grievance to a specific person, **only that assigned person** sees the work assigned to them in their list area (`g.assignedToUserId == currentUser.id`).
- **Employee**: continues to see **only** their own submitted grievances (`GET /api/v1/grievances/my`).

---

## 2. Current Codebase Findings

- [app_router.dart](file:///E:/GS/GS_MOBILE/lib/core/routing/app_router.dart): `/admin` routes currently allow both `UserRole.admin` and `UserRole.superAdmin`, and `/super-admin` route is still registered.
- [grievances_list_screen.dart](file:///E:/GS/GS_MOBILE/lib/screens/grievances_list_screen.dart): `_isAdmin` treats `ADMIN` and `SUPER_ADMIN` identically and fetches all rows from `GET /api/v1/admin/grievances` without filtering by `assignedToUserId`.
- [grievance_card.dart](file:///E:/GS/GS_MOBILE/lib/widgets/grievance_card.dart): footer displays `category · department · submitter` (for admins), and does **not** display `assignedToName`.
- [admin_dashboard_screen.dart](file:///E:/GS/GS_MOBILE/lib/screens/admin_dashboard_screen.dart): KPI numbers come from `GET /api/v1/admin/dashboard`.
- [admin_service.dart](file:///E:/GS/GS_MOBILE/lib/services/admin_service.dart): `getGrievances(...)` supports `status`, `categoryId`, `departmentId`, `overdueOnly` — does **not** yet pass `assignedToUserId`.
- `GrievanceDetailScreen`: assignee dropdown currently pulls from category handlers / admin users whose role is `ADMIN`.

---

## 3. Proposed Implementation Plan

1. **Remove `SUPER_ADMIN` from active workflow**
   - Restrict `/admin` routes in `app_router.dart` to `UserRole.admin`.
   - Remove `Super Admin` test account chip from `login_screen.dart`.
   - Keep `UserRole.fromString(...)` safe if an unexpected role string ever arrives.

2. **Role-Based List Scoping (`grievances_list_screen.dart` & `admin_service.dart`)**
   - **HR Admin**: Calls `GET /api/v1/admin/grievances` → sees **all** grievances.
   - **Assigned Person (Handler)**: Sees **only** grievances where `g.assignedToUserId == currentUser.id`.
   - **Employee**: Continues to call `GET /api/v1/grievances/my` → sees **only** their own submitted grievances.
   - Add optional `int? assignedToUserId` query parameter to `AdminService.getGrievances(...)` for server-side filtering once backend supports it.
   - Keep the `X / Y` count badge and dashboard KPI cards aligned with the same scoped list.

3. **Card UI Update (`grievance_card.dart`)**
   - Display **`Assigned: <assignedToName>`** (or **`Unassigned`** when `assignedToUserId == null`) on queue cards so ownership is immediately clear.

4. **Tests (`test/widget_test.dart`)**
   - HR Admin sees all tickets.
   - Assigned person sees only tickets where `assignedToUserId == currentUser.id`.
   - `GrievanceCard` renders `Assigned: <name>` / `Unassigned` without overflow.
   - Verify with `dart analyze` and `flutter test --no-pub`.

---

## 4. Open Question / Backend Blocker to Resolve Before Coding

> **How do we distinguish HR Admin from an Assigned Person (Handler)?**

Currently in the app, assigned handlers also appear to have `role: "ADMIN"` in `/auth/me`. Before implementing, confirm which approach the backend uses:

- **Option A (Recommended — Backend-enforced)**: `GET /api/v1/admin/grievances` and `GET /api/v1/admin/dashboard` automatically scope rows using the authenticated JWT's user ID and role.
- **Option B (Role/Flag in `AuthUser`)**: Backend returns a distinct role (e.g., `HANDLER` / `EMPLOYEE`) or a flag (e.g., `isPrimaryAdmin` / `canViewAll`) in `/auth/me` so mobile can cleanly differentiate full-queue HR Admins from assigned-only handlers.

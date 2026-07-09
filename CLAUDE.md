# Institute Management System

Flutter + Firebase app for a single institute, with three roles: Student, Teacher, Admin.

**Deadline context:** solo build, 3-day production launch (started 2026-07-09). Scope is deliberately cut down from the full feature set to fit that window — see "Remaining roadmap" and "Important decisions" below before assuming something is missing by accident.

## Technology

- Flutter, Provider (state management)
- Firebase Authentication (email/password only, no self-registration)
- Cloud Firestore (Native mode, project `sabinkc9812`)
- Cloudinary (unsigned upload preset) for file storage — **not** Firebase Storage
- `get_it` as a service locator for repositories (Provider is reserved for `ChangeNotifier` state, e.g. `AuthProvider`)

## Architecture

Clean Architecture, deliberately **lightened** for the 3-day timeline: each feature has a `repository/` (interface + Firestore implementation) and `providers/`/`screens/`, but the separate domain-entity and use-case layers were dropped — the data model doubles as the domain entity, and screens/providers call repositories directly. Don't reintroduce that ceremony unless the timeline pressure is gone; it was a deliberate trade, not an oversight.

Folder structure: organized by **domain concept** (`courses`, `batches`, `attendance`, `fees`, ...) rather than by role, since entities like `Batch` are shared across roles with only the presentation differing. Within a feature, role-specific screens live under `screens/admin/`, `screens/teacher/`, `screens/student/`.

```
lib/
  core/            # theme, routing (AuthGate), DI (get_it), shared widgets, services, constants
  features/
    auth/          # login, role-redirect, AuthProvider
    people/        # student + teacher profiles (admin CRUD)
    courses/       # course catalog (admin CRUD)
    batches/       # batches + roster management (admin CRUD) + roster views (teacher/student)
    attendance/    # teacher marks, student views history+% (Day 2)
    notices/       # publish (admin/teacher) + feed (all roles) (Day 2)
    materials/     # teacher upload / student+teacher browse via Cloudinary (Day 2)
    assignments/   # teacher create/grade, student submit (Day 3)
    fees/          # admin invoice + record payment, student due banner + history (Day 3)
    student/       # student home: grid nav to batches/attendance/notices/materials/assignments/fees
    teacher/       # teacher home: grid nav to batches/notices/materials/assignments (no fees - teacher has no fee permissions)
    admin/         # admin dashboard: 4 live count cards (Students/Teachers/Active Batches/Fees Due) + Students/Teachers/Courses/Batches/Notices/Fees nav tiles
```

## Current status

**As of 2026-07-09, code-complete state is ahead of the last on-device verification.** Day 1 was verified end-to-end on-device. Day 2 (attendance, notices, materials, batch roster views) has since been fully **written and wired in** — `flutter analyze` is clean and every screen is reachable from the student/teacher/admin home grids — but has **not yet been click-tested on-device this session**. Treat Day 2 as "should work, unverified" until it's actually run, per the "test each module before moving on" dev rule below.

- Firebase backend live: Firestore + Auth (email/password) enabled, security rules deployed and already cover **all** collections including `assignments`/`submissions` and `feeInvoices`/`transactions` (role/status read from `users/{uid}` via `get()`, not a custom claim) — rules were written ahead of the Day 3 UI that will use them.
- Cloudinary configured: cloud name `diu0dlyft`, unsigned preset `institute_management` (see `lib/core/constants/app_config.dart`). Exercised by the Day 2 materials-upload screen (`features/materials/screens/teacher/material_upload_screen.dart`) — confirm on-device along with the rest of Day 2.
- Auth flow implemented and verified: login screen, `AuthGate` role-redirect, logout. No self-registration — admin creates every account.
- Admin CRUD implemented and verified: Student, Teacher, Course, Batch (create/edit/deactivate, batch roster assign/remove). Course create specifically confirmed on-device; others written the same way but not each individually click-tested yet.
- **Day 2 done (code, unverified on-device):** batch roster views (teacher/student), attendance (teacher marks via `mark_attendance_screen.dart`, teacher history, student views history+%), notices (publish + role-scoped feed), materials (teacher upload / teacher+student browse). Student and teacher home screens are real grids into these now, not placeholders.
- **Day 3, Assignments done (code, unverified on-device, built 2026-07-09):** `features/assignments/` — teacher creates (title/description/batch/due date) and grades (per-student dialog: grade + optional feedback) via `AssignmentFormScreen`/`GradeSubmissionsScreen`; student browses across their batches and submits/resubmits via `SubmitAssignmentScreen` (resubmit locked once graded, client-side only — rules would still allow it). One `submissions/{studentUid}` doc per student per assignment, written with `set(merge:true)` so the same call handles first submit and resubmit. Wired into both home screens and `injection_container.dart`. Admin has **no** assignments UI, matching the existing precedent that admin's home only surfaces Students/Teachers/Courses/Batches/Notices — not Materials or Attendance either.
- **Day 3, Fees done (code, unverified on-device, built 2026-07-09):** `features/fees/` — admin creates invoices (student picked from `PeopleRepository.streamStudents()`, amount, description, due date) via `InvoiceFormScreen`, and records payment via a confirm dialog on the shared `InvoiceDetailScreen` (`canRecordPayment: true`). "Record payment" always marks the **full** invoice amount paid — no partial-payment amount entry, matching the `due`/`paid`-only status decision — and atomically writes a `transactions/{id}` doc + flips `feeInvoices/{id}.status` via a Firestore `WriteBatch`. Student sees a due-banner (total outstanding, red if any invoice is overdue — client-computed, same pattern as the Day 2 low-attendance banner) plus per-invoice payment history, read-only (`canRecordPayment: false`). **Teacher has no fees UI at all** — the security rules never grant teachers any fee permission, so there's nothing for a teacher screen to do here.
- **Day 3, admin dashboard count cards done (code, unverified on-device, built 2026-07-09):** `AdminHomeScreen` now shows a 2x2 grid of live `_CountCard`s above the nav tiles — Students (`PeopleRepository.streamStudents().length`), Teachers (`streamTeachers().length`), Active Batches (`streamBatches().where(isActive).length`), Fees Due (sum of unpaid `FeeInvoice.amount` from `FeeRepository.streamAll()`, shown as ₹, not a count). All client-computed from the same streams the list screens already use — no new aggregation query or Cloud Function. **This closes out all of Day 3's originally-scoped work** — nothing left to build for the 3-day plan except verification.
- Android is the only configured platform so far (`flutterfire configure` for iOS failed locally on a missing Ruby `xcodeproj` gem; not blocking, just not done yet).
- `file_picker` is back in `pubspec.yaml` at **10.3.10** (pinned, not `^`) — the earlier 11.0.2/11.0.1 `FilePickerPlugin` Android build breakage is why it's pinned instead of caret-ranged. `fl_chart` was also added (not yet used by any screen — likely intended for the Day 3 admin dashboard, despite the original scope doc saying "no charts"; confirm intent before building charts).
- A seed admin account exists in the live Firestore/Auth for testing: `admin@institute.test` / `AdminPass123!`. A test course ("Spoken English") also exists from verification — safe to delete/edit, it's not real data.
- Known emulator gotcha: an emulator can wedge (100%+ CPU pegged, `adb shell` hangs even though `adb devices` shows it as attached). Fix is `adb kill-server`, kill the `qemu-system-aarch64` process, and relaunch — don't wait it out.

## Roles

Student, Teacher, Admin — see the published design doc (3-Day Production MVP Plan artifact) for the full feature breakdown per role.

## Remaining roadmap

**Day 2 (code complete, needs on-device verification):** batch roster views for teacher/student, attendance (teacher marks, student views history+%), notices (publish + feed), materials (teacher upload / student browse via Cloudinary). **Deliberately deferred verification:** user chose to build Day 3 first and on-device test Day 2 + Day 3 together afterward, rather than testing Day 2 before starting Day 3 (deviation from the usual "test each module before moving on" rule, made knowingly on 2026-07-09). Don't assume Day 2 was skipped by accident — it just hasn't been clicked through yet.

**Day 3:** assignments (create/submit/grade), fees (invoice/payment/history + client-computed due banner), and admin dashboard count cards — **all code complete**, see Current status above. All that's left across the whole 3-day plan: security rules hardening pass (rules already cover every collection in use, this is just a final review, not new rules), on-device golden-path check per role (covers Day 2 + Day 3 together, deliberately deferred until now), build + release.

**Explicitly deferred past these 3 days (not bugs if missing):** self-registration/approval workflow, enrollment request/approval collection (admin assigns directly instead), FCM push notifications, scheduled Cloud Functions (no billing plan for Functions), CSV/report exports, in-app notification center, partial-payment invoice status.

## Database structure (Cloud Firestore)

| Collection | Notes |
|---|---|
| `users/{uid}` | `role` (student/teacher/admin), `status` (active/inactive), name/email/phone/photoUrl. Source of truth for auth/rules. |
| `students/{uid}` | Student-specific fields + `batchIds: string[]` (denormalized; admin writes this directly — no enrollment-approval collection). Also carries name/email/phone/status denormalized from `users` for list-screen queries. |
| `teachers/{uid}` | Teacher-specific fields, same denormalization pattern as `students`. |
| `courses/{courseId}` | Name, description, duration, fee amount/type, isActive. |
| `batches/{batchId}` | courseId/courseName, teacherId/teacherName (denormalized), schedule, room, capacity, isActive. |
| `attendanceRecords/{id}` | Top-level (not nested) so it's queryable by `studentId` directly. One doc per student per session. |
| `assignments/{id}` + `submissions/{studentUid}` (subcollection) | Teacher-created, batch-scoped; one submission doc per student. |
| `materials/{id}` | Course- or batch-scoped file references (Cloudinary URLs). |
| `feeInvoices/{id}` + `transactions/{id}` (subcollection) | `status` simplified to `due`/`paid` only for v1 (no partial/overdue automation). |
| `notices/{id}` | audience: all / course / batch. |

Removed vs. the original full design: `enrollments` collection (replaced by `students.batchIds`), `notifications` collection (no FCM in v1).

## Important decisions

- **Firebase project is reused, not dedicated.** Project `sabinkc9812` is an existing personal project — creating a fresh project hit a GCP account project-quota limit, and deleted projects still count against quota for ~30 days. Don't assume this project is clean/isolated.
- **No Cloud Functions, no custom claims.** The project is on the free Spark plan; Cloud Functions require Blaze (billing). Admin-creates-user uses a secondary named `FirebaseApp` + `FirebaseAuth.instanceFor()` client-side trick instead (creates the Auth user without signing out the admin). Security rules read role from the `users/{uid}` Firestore doc via `get()`.
- **Storage is Cloudinary, not Firebase Storage.** Firebase now requires the Blaze plan to provision any Storage bucket at all, even within the free quota. User declined Blaze, so file storage uses Cloudinary's free tier with an unsigned upload preset. **Known trade-off:** unsigned uploads can't enforce per-user/role authorization the way Firebase Storage Security Rules can — only coarse restrictions (file type/size/folder on the preset itself). Do authorization checks in Firestore rules/app logic, not at the storage layer.
- **Android applicationId is `com.sabinkc.institute_management`** (changed from the `flutter create` default `com.example.institute_management` to match the Firebase Android app registration created via `flutterfire configure`). The Kotlin `namespace` was deliberately left as `com.example.institute_management` since `namespace` and `applicationId` are independent in modern AGP and changing only `applicationId` avoided moving source files.

## Development rules

- Prefer reusable widgets (see `core/widgets/`: `PrimaryButton`, `AppTextField`, `EmptyState`, `ErrorView`, `LoadingIndicator`, `RoleScaffold`) over one-off inline widgets.
- Follow the existing folder structure (domain-concept features, not per-role duplication).
- Do not remove existing working features when adding new ones.
- Explain planned changes before modifying files.
- Test each module after implementing it (on-device or emulator run, not just `flutter analyze`) before moving to the next.

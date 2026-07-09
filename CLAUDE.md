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
    batches/       # batches + roster management (admin CRUD)
    student/       # student home (placeholder, Day 2/3)
    teacher/       # teacher home (placeholder, Day 2/3)
    admin/         # admin dashboard shell
```

## Current status

**Day 1 is complete and verified on-device (Android emulator, 2026-07-09)** — not just written, actually confirmed working: login validation, Firebase Auth error handling, admin login → Firestore role lookup → role-redirect to Admin Dashboard, and a full Course create (form → Firestore write → security rules allow it → new doc appears live in the list) all observed working end-to-end.

- Firebase backend live: Firestore + Auth (email/password) enabled, security rules v1 deployed (role/status read from `users/{uid}` via `get()`, not a custom claim).
- Cloudinary configured: cloud name `diu0dlyft`, unsigned preset `institute_management` (see `lib/core/constants/app_config.dart`). Not yet exercised by any screen (no upload UI built yet).
- Auth flow implemented and verified: login screen, `AuthGate` role-redirect, logout. No self-registration — admin creates every account.
- Admin CRUD implemented and verified: Student, Teacher, Course, Batch (create/edit/deactivate, batch roster assign/remove). Course create specifically confirmed on-device; others written the same way but not each individually click-tested yet.
- Student and Teacher home screens are placeholders only — their real features are Day 2/3 work (not started).
- Android is the only configured platform so far (`flutterfire configure` for iOS failed locally on a missing Ruby `xcodeproj` gem; not blocking, just not done yet).
- `file_picker` is **not** currently a dependency — it was added preemptively, but its 11.0.2 (and 11.0.1) Android build broke with `cannot find symbol FilePickerPlugin` in `GeneratedPluginRegistrant.java`. Removed since nothing used it yet. Re-add and re-verify carefully when building upload features (Day 2/3), it may need a different major version or a workaround.
- A seed admin account exists in the live Firestore/Auth for testing: `admin@institute.test` / `AdminPass123!`. A test course ("Spoken English") also exists from verification — safe to delete/edit, it's not real data.
- Known emulator gotcha: an emulator can wedge (100%+ CPU pegged, `adb shell` hangs even though `adb devices` shows it as attached). Fix is `adb kill-server`, kill the `qemu-system-aarch64` process, and relaunch — don't wait it out.

## Roles

Student, Teacher, Admin — see the published design doc (3-Day Production MVP Plan artifact) for the full feature breakdown per role.

## Remaining roadmap

**Day 2 (not started):** batch roster views for teacher/student, attendance (teacher marks, student views history+%), notices (publish + feed), materials (teacher upload / student browse via Cloudinary).

**Day 3 (not started):** assignments (create/submit/grade), fees (invoice/payment/history + client-computed due banner), admin dashboard count cards, security rules hardening pass, on-device golden-path check per role, build + release.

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

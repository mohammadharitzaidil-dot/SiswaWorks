# SiswaWorks — Complete Application & Technical Knowledge Base

> **Purpose of This Document (AI & Developer Context Guide)**
> This document is the single, authoritative source of truth for the **SiswaWorks** mobile application. It is designed to be uploaded directly to AI coding assistants (ChatGPT, Claude, Gemini, Antigravity, Cursor, GitHub Copilot) or read by teammates so they immediately understand **100% of the product vision, user roles, business rules, UI flows, pure-Dart matching algorithms, native Android platform channels, external APIs, and Cloud Firestore schemas/security rules** without guessing.
>
> *Note: The root `README.md` and early files under `docs/AUTH_*.md` / `docs/FOUNDATION_*.md` are historical milestone records. This document reflects the complete, current codebase.*

---

## 1. Executive Summary & Domain Context

- **Application Name:** SiswaWorks
- **Application ID / Package Name:** `com.siswaworks.app`
- **Target Institution:** Universiti Tun Hussein Onn Malaysia (**UTHM** — Parit Raja Main Campus & Pagoh Higher Education Hub Branch Campus)
- **Academic Course Context:** `BIT34103 — Pembangunan Aplikasi Mudah Alih` (Mobile Application Development)
- **Primary Languages (Full Bilingual UI):** English (`en`) and Bahasa Melayu (`ms`), with a mandatory first-launch language chooser and live in-app switching.
- **Canonical Timezone Invariant:** **Malaysian Standard Time (`MYT`, `UTC+8`)**. Every class timetable block, job shift start/end, single-day shift boundary, and monthly quota key (`YYYY-MM`) is evaluated in `UTC+8` both in Dart (`lib/core/l10n/bilingual.dart`) and in Cloud Firestore Security Rules (`firestore.rules`).
- **Canonical Currency Convention:** Malaysian Ringgit (`MYR`), stored in Firestore as non-negative integer **sen** (`payAmountSen`, where `1000` = `RM 10.00`) to eliminate floating-point rounding bugs.

### What Problem SiswaWorks Solves
University students frequently seek short-term, part-time shifts on campus (event ushering, F&B booths, peer tutoring, AV/technical crew, registration desks), while campus organisers (faculties, student clubs, residential colleges, university centres) struggle to recruit verified students rapidly during peak events such as convocation, orientation week, and faculty festivals.

**SiswaWorks bridges both sides safely:**
1. **Schedule-Safe Student Matching:** Students enter (or confirm zero) weekly UTHM class sessions in MYT and select their skills/preferred categories. A deterministic matching engine filters out shifts that overlap with lectures/labs or require missing skills in the **Recommended** feed, while flagging exact clashes and skill gaps with warning confirmation dialogs in **All Jobs**.
2. **Verified Campus Organisers:** Organiser accounts cannot publish live jobs until they upload a signed/stamped PDF verification document (up to 900 KB) and are approved by an authorized UTHM Reviewer via an in-app PDF review queue.
3. **Contextual Shift Intelligence:** Every job is pinned on an interactive **OpenStreetMap** UTHM campus map, and outdoor campus venues automatically fetch hourly **Open-Meteo** temperature and rain-probability forecasts for the exact shift window.
4. **Quota & Academic Freemium Model:** Approved organisers receive **10 published job posts/month** on the Free Campus Tier and can simulate upgrading to **Organiser Premium (30 posts/month + Featured Organiser priority sorting)** via a clearly labelled, non-payable RM 9.90 academic e-commerce simulation.

---

## 2. User Roles & Capabilities Matrix

| Persona / Role | Firestore Identity Condition | Core Capabilities |
| :--- | :--- | :--- |
| **Student (Individual)** | `users/{uid}.accountType == 'individual'` (with `email_verified == true`) | • Manage weekly MYT class timetable & confirm schedule (including 0-class weeks)<br>• Configure display name, up to 12 UTHM skills, and up to 8 preferred job categories<br>• Browse **Recommended** (clash-free, skill-matched, priority-sorted) & **All Jobs** feeds<br>• Search & filter jobs by category; inspect UTHM OpenStreetMap pins & Open-Meteo rain advisories<br>• Apply to open shifts (with clash/skill warning confirmation dialog if ineligible)<br>• Track live application statuses (`Pending`, `Accepted`, `Rejected`) |
| **Organiser (Organization)** | `users/{uid}.accountType == 'organization'` + `organization_requests/{uid}` | • Download official PDF verification template & upload signed/stamped PDF (`<= 900 KB`)<br>• Save/edit organisation registration drafts or reopen pending/rejected submissions<br>• Create, revise, and delete unpublished job drafts (even before admin approval; drafts consume 0 quota)<br>• Once `organization_requests/{uid}.status == 'approved'`: publish jobs to students (uses monthly quota), close open job intake, and review applicants (**Accept** / **Reject**)<br>• View Organiser Dashboard KPIs & activate 30-day **Demo Premium** (`30 posts/mo` + priority placement) |
| **Admin / Organisation Reviewer** | `users/{uid}.accountType == 'individual'` **AND** `admins/{uid}.role == 'organizationReviewer'` (server-provisioned) | • Retains full Student Shell access plus an **Admin: Organization Review Queue** card in Profile<br>• Streams all `pending` organisation requests in FIFO order<br>• Sees automatic fuzzy duplicate-name warnings across pending requests<br>• Renders uploaded PDF verification blobs page-by-page via native Android `PdfRenderer`<br>• Transactionally **Approves** or **Rejects** (with mandatory rejection reason, self-review blocked) |

---

## 3. Technology Stack & Dependencies

### SDK & Platform Targets
- **Flutter SDK:** Verified on Flutter `3.47.5` (stable) / Dart `^3.13.4`
- **Primary Target:** Android (`applicationId = "com.siswaworks.app"`, Java/Kotlin JVM 17, `android.permission.INTERNET` enabled in `android/app/src/main/AndroidManifest.xml`)
- **Firebase Project:** `siswaworks` (Project Number `934467063989`), configured for Android, Web, and Windows in `lib/firebase_options.dart` (plus local Auth/Firestore Emulator mode under demo project `demo-siswaworks`)

### Packages (`pubspec.yaml`)

| Package | Version | Role in SiswaWorks |
| :--- | :--- | :--- |
| `firebase_core` | `^5.1.0` | Initializes default Firebase app (or `demo-siswaworks` in debug emulator mode) |
| `firebase_auth` | `^7.0.1` | Email/Password sign-in & sign-up, email verification, password reset, Google credential sign-in |
| `cloud_firestore` | `^7.1.0` | Real-time NoSQL database & multi-document atomic transactions for all app domain state |
| `google_sign_in` | `^7.2.0` | Native Google authentication flow (Web uses `FirebaseAuth.signInWithPopup`) |
| `flutter_localizations` & `intl` | SDK / `^0.20.3` | ARB-generated `AppLocalizations` (`en` and `ms` catalogs) |
| `shared_preferences` | `2.5.3` | Persists `settings.language_code` locally across sessions and logouts via `SharedPreferencesAsync` |
| `flutter_map` & `latlong2` | `^8.4.0` / `^0.10.1` | Renders interactive OpenStreetMap tiles and UTHM building GPS markers |
| `http` | `^1.6.0` | Queries the keyless Open-Meteo REST forecast API (`api.open-meteo.com/v1/forecast`) |
| `video_player` | `^2.14.1` | Plays the locally bundled tutorial video (`assets/videos/siswaworks_tutorial.mp4`) |

### Native Android Platform Integration (Zero Extra Plugins)
- **`MainActivity.kt` (`MethodChannel("siswaworks/documents")`)**: Handles PDF template export (`Intent.ACTION_CREATE_DOCUMENT` from `android/app/src/main/assets/organization-template.pdf`), PDF evidence picking (`Intent.ACTION_OPEN_DOCUMENT` with 900 KB cap and `%PDF-` header check), and off-UI-thread PDF page rasterization (`android.graphics.pdf.PdfRenderer` → PNG bytes).

---

## 4. Complete Repository & Source File Map

```text
siswaworks/
├── android/
│   └── app/
│       ├── build.gradle.kts                          # Android app config (com.siswaworks.app, JVM 17, Google Services)
│       ├── google-services.json                      # Firebase Android config (siswaworks)
│       └── src/main/
│           ├── AndroidManifest.xml                   # Declares INTERNET permission & MainActivity
│           ├── assets/organization-template.pdf      # Official PDF verification form template exported via SAF
│           └── kotlin/com/siswaworks/app/
│               └── MainActivity.kt                   # Native Kotlin MethodChannel("siswaworks/documents")
├── assets/
│   └── videos/
│       └── siswaworks_tutorial.mp4                   # Bundled offline MP4 walkthrough video (~168 KB)
├── docs/                                             # Project documentation, verification records & this guide
├── lib/
│   ├── main.dart                                     # Entry point: WidgetsFlutterBinding + bootstrap() + runApp(MainApp)
│   ├── firebase_options.dart                         # FlutterFire generated options (Android, Web, Windows)
│   ├── app/
│   │   ├── app_theme.dart                            # Material 3 light theme (seed #006B61) & AppSpacing tokens
│   │   ├── bootstrap.dart                            # Composition root: Firebase init, emulator wiring, controllers
│   │   ├── main_app.dart                             # Root MaterialApp, session-keyed Navigator, global hooks
│   │   ├── auth_gate.dart                            # Top-level gate: FirstLanguagePrompt -> AuthStatus -> OnboardingGate
│   │   ├── onboarding_gate.dart                      # Email verification, role creation, org verification & shell routing
│   │   ├── review_queue.dart                         # Admin pending org review queue, duplicate detector & PDF viewer
│   │   ├── welcome_screen.dart                       # Early foundation welcome screen widget
│   │   └── shells/
│   │       ├── student_shell.dart                    # 4-tab NavigationBar shell for verified Individual/Student users
│   │       └── organiser_shell.dart                  # 4-tab NavigationBar shell for approved Organization users
│   ├── core/
│   │   ├── catalog/
│   │   │   └── uthm_catalog.dart                     # Canonical UTHM venues (10), categories (8) & skills (12) + GPS pins
│   │   ├── l10n/
│   │   │   └── bilingual.dart                        # tr(en, ms) helper + MYT (UTC+8) date/time conversion utilities
│   │   ├── services/
│   │   │   └── open_meteo_service.dart               # Hourly MYT outdoor shift weather client & rain-warning logic
│   │   └── widgets/
│   │       ├── app_message.dart                      # Standardized inline alert/error banner with optional retry button
│   │       ├── app_page.dart                         # Responsive centered scrollable form/page container
│   │       ├── app_primary_button.dart               # Full-width accessible 48dp minimum FilledButton wrapper
│   │       ├── emulator_badge.dart                   # Pill badge indicating LOCAL EMULATOR vs LIVE: siswaworks
│   │       └── success_celebration_dialog.dart       # CustomPainter confetti + animated checkmark celebration modal
│   ├── features/
│   │   ├── auth/
│   │   │   ├── data/
│   │   │   │   ├── auth_repository.dart              # Abstract AuthRepository interface (enables fake repo testing)
│   │   │   │   └── firebase_auth_repository.dart     # FirebaseAuth + GoogleSignIn + signup_intents writer + error mapper
│   │   │   ├── domain/
│   │   │   │   ├── auth_failure.dart                 # Sanitized AuthFailure & AuthFailureCode enum
│   │   │   │   ├── auth_session.dart                 # Immutable AuthSession(uid, email) value object
│   │   │   │   └── login_validation.dart             # Pure-Dart email regex & non-trimming password presence checks
│   │   │   └── presentation/
│   │   │       ├── account_screen.dart               # Fallback basic session screen (email, settings, sign out)
│   │   │       ├── auth_controller.dart              # Generation-safe ChangeNotifier driving AuthStatus transitions
│   │   │       ├── auth_error_message.dart           # Maps AuthFailureCode to localized AppLocalizations messages
│   │   │       └── login_screen.dart                 # Unified Sign In / Sign Up (Individual vs Org) / Reset / Google UI
│   │   ├── help/
│   │   │   └── presentation/
│   │   │       └── tutorial_video_screen.dart        # MP4 player with Play/Pause, Replay, 1.0x/1.5x speed & 4 seek chapters
│   │   ├── jobs/
│   │   │   ├── applications.dart                     # Barrel export for candidate & student application views
│   │   │   ├── jobs_page.dart                        # Standalone Scaffold wrapper (used by pre-approval orgs to draft jobs)
│   │   │   ├── domain/
│   │   │   │   ├── job_listing.dart                  # JobListing & JobApplicationRecord Firestore models
│   │   │   │   └── job_matching_engine.dart          # Pure-Dart MYT timetable clash, skill match & priority sorting engine
│   │   │   └── presentation/
│   │   │       ├── student_jobs_tab.dart             # Recommended vs All Jobs segmented feed, search & category chips
│   │   │       ├── job_detail_screen.dart            # Full shift details, clash warning modal, atomic apply & close job
│   │   │       ├── job_external_services_card.dart   # Embedded FlutterMap (OSM) pin + Open-Meteo outdoor forecast card
│   │   │       ├── student_applications_tab.dart     # Student's live application tracker filtered by decision status
│   │   │       ├── organiser_posts_tab.dart          # Organiser's job list filtered by All / Open / Drafts / Closed
│   │   │       ├── job_editor_screen.dart            # Create/edit/delete job drafts & atomic publish with quota deduction
│   │   │       └── organiser_candidates_screen.dart  # Applicant list with skill-match stars & atomic Accept/Reject actions
│   │   ├── premium/
│   │   │   └── presentation/
│   │   │       ├── organiser_dashboard_tab.dart      # Monthly quota bar, 4 live KPI cards & active open posts overview
│   │   │       └── organiser_premium_tab.dart        # Free vs Premium comparison, simulated RM 9.90 checkout & receipts
│   │   ├── profile/
│   │   │   └── presentation/
│   │   │       ├── student_profile_tab.dart          # Display name, skills, preferred categories, Admin queue link, settings
│   │   │       └── organiser_profile_tab.dart        # Verified org summary card, contact display name, tutorial & settings
│   │   ├── settings/
│   │   │   ├── data/
│   │   │   │   └── locale_store.dart                 # LocaleStore interface & SharedPreferencesLocaleStore
│   │   │   └── presentation/
│   │   │       ├── first_language_prompt.dart        # Non-dismissible first-launch language selection dialog
│   │   │       ├── locale_controller.dart            # ChangeNotifier managing active Locale ('en'/'ms') & load/save retries
│   │   │       └── settings_screen.dart              # Radio-button language switcher screen
│   │   └── timetable/
│   │       ├── domain/
│   │       │   └── class_session.dart                # ClassSession (dayOfWeek, startMinute, endMinute) & TimetableMeta
│   │       └── presentation/
│   │           └── student_timetable_tab.dart        # Weekly class schedule CRUD + Confirm / Zero-Class Confirm banner
│   └── l10n/
│       ├── app_en.arb                                # English ARB catalog
│       ├── app_ms.arb                                # Bahasa Melayu ARB catalog
│       └── app_localizations*.dart                   # Generated type-safe localization delegates
├── firestore.rules                                   # 597-line production Cloud Firestore Security Rules (v2)
├── firebase.json                                     # FlutterFire mapping + local Auth (9099) & Firestore (8080) emulators
└── test/                                             # 45 Flutter unit/widget tests + 35 Node.js Firestore security rule tests
```

---

## 5. Architecture, Bootstrapping & Navigation State Machine

### 5.1 Composition Root (`lib/app/bootstrap.dart`)
Firebase is **never** initialized inside widget `build()` or `initState()` methods. Instead, `main()` awaits `bootstrap()`:
1. Reads compile-time environment flag `const useEmulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS')`.
   - Throws `StateError` if `useEmulators == true` in a non-debug (`!kDebugMode`) build so production APKs can never accidentally point to local emulators.
   - When `useEmulators == false` (default): initializes Firebase with `DefaultFirebaseOptions.currentPlatform` (`projectId: 'siswaworks'`).
   - When `useEmulators == true`: initializes `demoProjectId: 'demo-siswaworks'`, disables Firestore local persistence, and connects Auth (`9099`) and Firestore (`8080`) to `FIREBASE_EMULATOR_HOST` (defaulting to `10.0.2.2` on Android or `127.0.0.1` elsewhere).
2. Loads saved language preference via `LocaleController.load()`.
3. Starts the Firebase Auth state stream via `AuthController.start()`.
4. Returns `AppDependencies` into `MainApp`.

### 5.2 Session-Keyed Navigator Security (`lib/app/main_app.dart`)
`MainApp` assigns `key: ValueKey((authController.status, authController.session?.uid))` directly to `MaterialApp`.
- **Why this matters:** Whenever a user signs in, signs out, or switches accounts, Flutter recreates the entire `Navigator` tree from scratch — guaranteeing that pressing the Android system Back button can never expose routes from a previous user's session.
- Conversely, changing the app language (`LocaleController`) does **not** alter the `ValueKey`, so switching between English and Bahasa Melayu updates every screen in place without losing the current route or form inputs.

### 5.3 Global Startup & Routing Flowchart

```mermaid
flowchart TD
    Boot["main() -> bootstrap()"] --> LangCheck{"localeController.needsLanguageChoice?"}
    LangCheck -- "Yes (first launch)" --> LangModal["Blocking FirstLanguagePrompt ('en' | 'ms')"]
    LangModal --> AuthSwitch
    LangCheck -- "No (saved preference)" --> AuthSwitch{"authController.status"}

    AuthSwitch -- "loading" --> Splash["Centered CircularProgressIndicator"]
    AuthSwitch -- "failed" --> AuthErr["AppMessage + Retry (authController.start)"]
    AuthSwitch -- "signedOut" --> Login["LoginScreen (Sign In / Sign Up / Reset / Google)"]
    AuthSwitch -- "signedIn" --> Onboard["OnboardingGate.load() (Server Read)"]

    Onboard --> EmailVer{"user.emailVerified?"}
    EmailVer -- "No" --> StepVerify["Step 'verify': Resend Verification Link / Check Again"]
    EmailVer -- "Yes" --> ProfileCheck{"users/{uid} exists?"}

    ProfileCheck -- "No" --> IntentCheck{"signup_intents/{uid} exists?"}
    IntentCheck -- "Yes ('individual'|'organization')" --> AutoCreate["Auto-create users/{uid} transaction"] --> Onboard
    IntentCheck -- "No (e.g. first Google login)" --> StepChoose["Step 'choose': Permanent Account Type Picker"] --> AutoCreate

    ProfileCheck -- "accountType == 'individual'" --> AdminCheck["Check admins/{uid}.role == 'organizationReviewer'"]
    AdminCheck --> NameCheck{"displayName non-empty?"}
    NameCheck -- "No" --> StepName["Step 'name': Complete Display Name (1..80 chars)"]
    NameCheck -- "Yes" --> StudentShell["StudentShell (4 Tabs: Jobs, Timetable, Applications, Profile)"]

    ProfileCheck -- "accountType == 'organization'" --> OrgReqCheck{"organization_requests/{uid}.status"}
    OrgReqCheck -- "Missing / 'draft' / 'rejected'" --> OrgForm["Org Registration Form + PDF Upload (<=900 KB) + Submit"]
    OrgReqCheck -- "'pending'" --> OrgPending["Pending Review Screen (Can Reopen Draft or Pre-Draft Jobs)"]
    OrgReqCheck -- "'approved'" --> OrgShell["OrganiserShell (4 Tabs: Dashboard, My Posts, Premium, Profile)"]
```

---

## 6. Deep Dive Into Every Feature & Business Rule

### 6.1 Localization & Timezone Utilities
- **First-Use Language Rule:** Regardless of the phone's OS language, `LocaleController` defaults to English (`en`) and sets `needsLanguageChoice = true` until `'en'` or `'ms'` is explicitly written to `SharedPreferencesAsync` (`settings.language_code`). Logging out preserves the chosen language; clearing app data re-triggers the prompt.
- **Two Complementary Translation Mechanisms:**
  1. `AppLocalizations` (`lib/l10n/app_en.arb` & `app_ms.arb`) for foundational, authentication, validation, and settings strings (parity-checked by `test/l10n_catalog_test.dart`).
  2. `tr(context, en: '...', ms: '...')` (`lib/core/l10n/bilingual.dart`) and bilingual fields on `UthmVenue` / `CatalogItem` for domain-rich campus screens.
- **MYT (`UTC+8`) Helpers (`lib/core/l10n/bilingual.dart`):**
  - `toMyt(DateTime)` shifts any instant to `UTC+8` (stored in UTC fields for deterministic arithmetic independent of the device's local OS timezone setting).
  - `fromMytComponents(year, month, day, hour, minute)` converts user-picked Malaysian date/time inputs back into exact UTC `DateTime`s for Firestore `Timestamp` storage.
  - `currentMytMonthKey()` produces `'YYYY-MM'` in `UTC+8`, matching `monthlyKey(request.time)` in `firestore.rules`.

---

### 6.2 Authentication & Privacy-Preserving Error Handling (`lib/features/auth/`)
- **`LoginScreen` Modes (`_AuthMode`):**
  1. **`signIn`**: Email + Password login, password visibility toggle, "Forgot password?" link, "Continue with Google" button, and two explicit registration entry links: **"Register as an individual"** (`accountType = 'individual'`) and **"Register an organization"** (`accountType = 'organization'`).
  2. **`signUp`**: Validates email format, minimum 6-character password, and matching confirmation password. Before creating the Firebase account, displays a confirmation dialog showing the chosen account type and email because **`accountType` is permanent and immutable once created**. On confirmation:
     - Calls `createUserWithEmailAndPassword`
     - Writes `signup_intents/{uid}` with `{'accountType': accountType}`
     - Sends the verification email via `user.sendEmailVerification()`
  3. **`reset`**: Calls `sendPasswordResetEmail`.
- **Security & UX Details:**
  - **No Account Enumeration:** `sendPasswordReset` swallows `user-not-found` and shows the same generic reset-sent message so attackers cannot probe which emails are registered. Similarly, `wrong-password`, `user-not-found`, `invalid-credential`, and `invalid-email` all map to `AuthFailureCode.invalidCredentials`.
  - **No Password Trimming:** `LoginValidation.password` never trims leading/trailing whitespace on passwords and does not enforce sign-up length rules on existing sign-in attempts.
  - **Live Locale Re-Validation:** Switching language after a failed validation re-runs `_formKey.currentState?.validate()` post-frame so error labels translate immediately without clearing typed inputs.
  - **Generation Counter Concurrency:** `AuthController` increments `_generation` on `start()` and `dispose()`, preventing stale async responses from mutating state after session changes.

---

### 6.3 Onboarding, Native PDF Evidence & Admin Organisation Review

#### Organisation Verification Workflow (`OnboardingGate`)
1. When an `organization` user verifies their email, `OnboardingGate` loads `organization_requests/{uid}` directly from `Source.server` (after forcing an ID token refresh `user.getIdToken(true)` so `request.auth.token.email_verified == true` is up to date in Firestore Security Rules).
2. **Fields collected (each `<= 160` chars):**
   - `officialName` (required for submission)
   - `organizationType` (required for submission)
   - `affiliation` (college, faculty, or campus — optional)
   - `representativeName` (required for submission)
   - `representativePosition` (required for submission)
3. **PDF Verification Document (`MethodChannel('siswaworks/documents')`):**
   - **Download Template (`saveTemplate`)**: Copies `android/app/src/main/assets/organization-template.pdf` to user storage as `SiswaWorks-template.pdf`.
   - **Upload/Replace PDF (`pickEvidence`)**: Validates that the chosen file is `<= 900 KB` (`900 * 1024` bytes in Kotlin; `<= 921,600` bytes in `firestore.rules`) and begins with the `%PDF-` header (`JVBERi[0-3].*` in Base64 in `firestore.rules`).
   - Uploading a PDF saves a transactional draft writing `{name, content: Blob(bytes), revision: expected + 1}` to `organization_requests/{uid}/documents/evidence` alongside the parent `organization_requests/{uid}` metadata document.
4. **Submitting & Reopening:**
   - **"Submit for review"** is enabled only when all required text fields are non-empty and `evidenceName != null`. It sets `status: 'pending'` and `submittedAt: serverTimestamp()`.
   - While `pending`, the organiser can tap **"Reopen as draft"** (transitions `pending` → `draft` so they can edit fields/PDF) OR tap **"Organization jobs"** to start preparing unpublished job drafts in `JobsPage` while waiting for admin approval.
   - If `rejected`, the reviewer's `rejectionReason` is displayed and the organiser can fix their details/PDF and resubmit.

#### Admin Reviewer Queue (`lib/app/review_queue.dart`)
- Provisioning: An individual user becomes an admin reviewer when a document `admins/{uid}` with `{'role': 'organizationReviewer'}` exists in Firestore (server/console-provisioned only; clients have read-only `get` access and zero write access to `admins`).
- Features:
  - Streams `organization_requests` where `status == 'pending'`, sorted oldest-first (`submittedAt` ascending).
  - **Duplicate / Similar Name Detection:** Strips non-alphanumeric characters and checks substring containment across all pending requests, warning the reviewer of `"Similar names: ..."` at the top of the detail view.
  - **In-App Native PDF Viewer (`_Pdf`)**: Loads the `Blob` inside a revision-checked transaction and renders each page via `MainActivity.kt` (`renderPage` using `android.graphics.pdf.PdfRenderer`) inside a pinch-zoomable `InteractiveViewer` with page navigation (`1 / N`).
  - **Transactional Decision (`decide`)**: Verifies `status == 'pending'` and matching `revision`, increments `revision + 1`, records `reviewedBy: uid` and `reviewedAt: serverTimestamp()`, and sets either `status: 'approved'` (`rejectionReason: ''`) or `status: 'rejected'` (requires non-empty `rejectionReason` up to 500 chars). `firestore.rules` enforces `request.auth.uid != uid` so reviewers cannot approve their own organisation.

---

### 6.4 Student Experience (`StudentShell`)

#### Tab 1: Campus Jobs (`StudentJobsTab`) & Pure-Dart Matching Engine (`JobMatchingEngine`)
- **Real-Time Streams Combined:** `users/{uid}` (skills & preferred categories), `timetables/{uid}` (`confirmed` flag), `timetables/{uid}/class_sessions`, `organiser_plans` (`tier == 'premium'`), and `jobs` (`status == 'open'`), plus a 20-second periodic timer so jobs passing their `deadlineAt` or `startsAt` automatically drop out of active intake (`job.isOpenForIntake(now)`).
- **Open Intake Predicate (`JobListing.isOpenForIntake(now)`):**
  - `status == 'open'`
  - `now < deadlineAt`
  - `now < startsAt`
  - `acceptedCount < requiredCount`
- **Clash & Skill Evaluation (`JobMatchingEngine.evaluate`):**
  - Converts `job.startsAt` and `job.endsAt` to MYT (`toMyt`).
  - Iterates over every MYT calendar date covered by the shift, finds `ClassSession`s matching `cursorDay.weekday`, constructs `classStart` and `classEnd` from `startMinute` / `endMinute`, and checks exact half-open interval overlap:
    `startMyt.isBefore(classEnd) && classStart.isBefore(endMyt)`
    *(Back-to-back boundaries, such as a class ending at `10:00` and a shift starting at `10:00`, do **not** clash).*
  - Computes `missingSkillIds` = skills in `job.requiredSkillIds` absent from `studentSkillIds`.
  - Computes `isOrganiserPremium` = `job.isPremiumSnapshot || activePremiumOrgUids.contains(job.ownerOrgUid)`.
  - Computes `matchesPreferredCategory` = `job.categoryId != null && preferredCategoryIds.contains(job.categoryId)`.
- **`Recommended` Sub-Tab (`buildRecommended`):**
  - **Locked Gate:** If `!timetableConfirmed`, displays a prompt card with quick buttons to **"Open Timetable"** or **"Browse All Jobs"**.
  - **Strict Eligibility Filter:** Includes **only** open-intake jobs where `timetableConfirmed && clashingSessions.isEmpty && missingSkillIds.isEmpty`.
  - **3-Tier Priority Sort Order:**
    1. `isOrganiserPremium == true` first (**Featured Organiser** boost)
    2. `matchesPreferredCategory == true` second
    3. Earliest `job.startsAt` ascending third
- **`All Jobs` Sub-Tab (`evaluateAll`):**
  - Shows all open-intake jobs matching search query (`title`, `description`, `venue`, `organizerName`) and optional category `FilterChip`, sorted chronologically by `startsAt`.
  - Displays color-coded status badges on every card:
    - `Featured Organiser` (amber)
    - Category badge
    - `Conflict-Free Match` (green) — or warning badges: `Timetable Unconfirmed`, `Class Clash (<COURSE_CODE>)` (red), `Missing N Skill(s)` (orange).

#### Job Detail, Warning Guardrail & Atomic Application (`JobDetailScreen`)
- Displays full shift metadata in MYT, pay rate (`RM X.XX per hour` or `per shift`), indoor/outdoor venue label, `acceptedCount/requiredCount`, applicant count, scope of work, required skill chips (with green checkmarks vs red warning icons per skill for students), and `JobExternalServicesCard` (OpenStreetMap + Open-Meteo weather).
- **Eligibility & Clash Warning Confirmation Popup:** If a student taps **Apply for This Job** when `evaluation.requiresApplyWarning == true`, an `AlertDialog` itemizes every issue (unconfirmed timetable, exact clashing course codes/days/MYT time ranges, and localized names of missing skills) and asks the student to choose **Cancel** or **Apply Anyway**.
- **Atomic Application Transaction (`_apply`):**
  - Document ID is deterministically `${jobId}_${studentUid}` in `applications`, making duplicate applications impossible.
  - Inside `db.runTransaction`: verifies application doesn't already exist, re-verifies live job intake is open, snapshots student's `displayName` and `skillIds` from `users/{uid}`, writes `applications/${jobId}_${uid}` (`status: 'pending'`), and increments `jobs/${jobId}.applicantCount` by `+1`.
  - Triggers `SuccessCelebrationDialog` upon creation!

#### Tab 2: My Timetable (`StudentTimetableTab`)
- Manages `timetables/{uid}` (`{confirmed: bool, updatedAt: Timestamp}`) and `timetables/{uid}/class_sessions/{sessionId}`.
- Add/Edit modal bottom sheet validates:
  - `courseCode`: auto-uppercased, trimmed, `1..24` chars (e.g., `BIT34103`)
  - `title`: trimmed, `1..120` chars
  - `dayOfWeek`: `1` (Monday) .. `7` (Sunday)
  - `startMinute` (`0..1439`) < `endMinute` (`1..1440`) in MYT
  - `location`: optional room/building (`0..120` chars)
- **Zero-Class Confirmation:** Students on semester break or free weeks can tap **"Confirm Zero-Class Timetable"** with 0 sessions to immediately unlock `Recommended` jobs with full availability. Students can also toggle **"Mark Unconfirmed"** while editing.

#### Tab 3: My Applications (`StudentApplicationsTab`)
- Streams `applications` where `studentId == uid`, sorted newest-first (`submittedAt` descending), with horizontal `FilterChip`s for `All`, `Pending`, `Accepted`, and `Rejected`.
- Tapping an application opens `JobDetailScreen` if the job is still `open`, or shows a localized `SnackBar` if the organiser has already `closed` the job post (since `firestore.rules` restricts student `jobs` reads to `status == 'open'`).

#### Tab 4: Student Profile (`StudentProfileTab`)
- Edits `displayName` (`1..80` chars), `skillIds` (`FilterChip` multi-select from the 12 UTHM skills), and `preferredCategoryIds` (`FilterChip` multi-select from the 8 UTHM categories).
- If `isReviewer == true`, renders the highlighted **Admin: Organization Review Queue** entry card.
- Links to **Help & App Video Tutorial**, **Language & Settings**, and **Sign out**.

---

### 6.5 Organiser Experience (`OrganiserShell`)

#### Tab 1: Organiser Dashboard (`OrganiserDashboardTab`)
- Displays official organisation name and current MYT month key (`YYYY-MM`).
- **Plan & Quota Card:** Streams `organiser_plans/{uid}` and `monthly_usage/{uid}/months/{YYYY-MM}`, rendering a progress bar of `usedCount / 10` (Free Plan) or `usedCount / 30` (active Demo Premium Plan), validity expiry date in MYT, a **New Job Draft** CTA, and a **Boost to 30/mo (Demo RM9.90)** shortcut.
- **4 Live KPI Tiles:** `Open Posts`, `Saved Drafts`, `Total Applicants` (sum across organiser's jobs), and `Accepted / Closed`.
- **Active Open Job Posts:** Lists up to 4 most recently published open jobs with direct navigation to `JobDetailScreen` / candidate management.

#### Tab 2: My Job Posts & Job Lifecycle (`OrganiserPostsTab` & `JobEditorScreen`)
- **Status Filters:** `All Posts`, `Open`, `Drafts`, `Closed` (sorted by `updatedAt` descending). Tapping a `draft` opens `JobEditorScreen`; tapping an `open` or `closed` job opens `JobDetailScreen` in organiser mode.
- **Draft Creation & Editing (`JobEditorScreen`):**
  - Selects UTHM Campus Venue (`venueId` dropdown auto-fills `venue` text, which can be customized with a specific room/booth up to 240 chars), Job Category (`categoryId`), Scope of Duties (`description` up to 2000 chars), Pay Rate in RM (converted to integer `payAmountSen`) + Pay Basis (`shift` or `hour`), Required Student Places (`1..500`), Required Skills (`0..12` skill chips), and MYT `startsAt`, `endsAt`, `deadlineAt` pickers.
  - Auto-populates `organizerName` from `organization_requests/{uid}.officialName`.
  - **Save Draft:** Writes `status: 'draft'` with monotonic `revision` (`1` on create, `revision + 1` in optimistic transaction on update). Drafts can be deleted freely (`_deleteDraft`) and **never consume monthly quota**.
- **Atomic Job Publication (`publish: true`):**
  - Enforces strict rules (both in Dart and `firestore.rules`):
    1. Organisation is `approved`.
    2. Non-empty `title`, `description`, `venue`, and `payAmountSen > 0`.
    3. `now < deadlineAt <= startsAt < endsAt`.
    4. **Single Malaysian Calendar Day Rule:** `startsAt` and `endsAt` must fall on the exact same MYT (`UTC+8`) calendar date!
    5. **Atomic Monthly Quota Deduction:** Inside a single Firestore transaction, transitions `jobs/{id}` from `draft` → `open` (setting `isPremiumSnapshot`, `publishedAt`, `publishedMonthKey`, `revision + 1`) AND increments `monthly_usage/{uid}/months/{YYYY-MM}.count` by `+1` (capped at `10` for Free or `30` for active Premium).
  - Displays `SuccessCelebrationDialog` when published!
- **Closing Intake & Reviewing Candidates (`JobDetailScreen` & `OrganiserCandidatesScreen`):**
  - Organisers can close an `open` job early (`status: 'closed'`, `closedAt: serverTimestamp()`), stopping new applications while keeping existing candidates reviewable.
  - In `OrganiserCandidatesScreen`, each applicant card displays their `displayName`, MYT submission time, and skill chips (skills matching `job.requiredSkillIds` are highlighted with a star icon).
  - **Accept (`_decide(app, true)`)**: Runs a Firestore transaction checking `status == 'pending'` and `acceptedCount < requiredCount`, updating `applications/{id}` (`status: 'accepted'`, `decidedAt`) AND `jobs/{jobId}` (`acceptedCount + 1`, `lastAcceptedStudentId: app.studentId`, `updatedAt`). Once `acceptedCount == requiredCount`, Accept buttons disable automatically and student intake closes.
  - **Reject (`_decide(app, false)`)**: Transactionally updates `applications/{id}` to `status: 'rejected'` with `decidedAt` without changing `acceptedCount`.

#### Tab 3: Premium & Quota — Academic E-Commerce Simulation (`OrganiserPremiumTab`)
- Presents side-by-side plan comparison cards:
  - **Free Campus Tier (`RM 0.00 / month`)**: 10 published job posts/month, standard listing, full candidate review.
  - **Organiser Premium Demo (`RM 9.90 / 30 days Simulated`)**: **30 published job posts/month** (3× quota), **Priority Placement** (sorted first in Student `Recommended`), and **Featured Organiser** badge on open posts.
- **Simulated Checkout Sheet (`_openMockCheckout`)**:
  - Displays an explicit `BIT34103` academic simulation disclaimer (`RM 0.00` real charge, zero card/bank PII collected).
  - Offers 3 simulated payment methods: `fpx_demo` (FPX Online Banking), `siswapay_demo` (SiswaPay Campus E-Wallet), and `card_demo` (Debit/Credit Card).
  - Executes an atomic transaction creating an immutable receipt in `demo_orders/{orderId}` (`amountSen: 990`, `status: 'simulated_paid'`, `isDemo: true`) paired with `organiser_plans/{uid}` (`tier: 'premium'`, `monthlyQuota: 30`, `lastOrderId: orderId`, `expiresAt: now + 30 days`), triggers `SuccessCelebrationDialog`, and lists all historical simulated receipts below.

#### Tab 4: Organiser Profile (`OrganiserProfileTab`)
- Shows verified organisation card (`officialName`, `organizationType`, `affiliation`, `representativeName`, `representativePosition`, account email, environment badge), editable contact `displayName` (`1..80` chars on `users/{uid}`), Tutorial Video launcher, Language & Settings, and Sign out.

---

## 7. Shared UTHM Campus Catalog (`lib/core/catalog/uthm_catalog.dart`)

> **Important Synchronization Rule:** All venue IDs, category IDs, and skill IDs below are hardcoded in **both** `UthmCatalog` (Dart) and `allowedVenueIds()` / `allowedCategoryIds()` / `allowedSkillIds()` in `firestore.rules`. Adding or renaming an ID requires updating both files and redeploying `firestore.rules`.

### 7.1 UTHM Campus Venues (10 Venues)

| `venueId` | English Label | Campus | GPS Coordinates (`Lat, Lng`) | Environment |
| :--- | :--- | :--- | :--- | :--- |
| `perpustakaan_ta` *(default fallback)* | Perpustakaan Tunku Tun Aminah (PTTA) | Parit Raja Main Campus | `1.8586, 103.0847` | Indoor (`isOutdoor: false`) |
| `dsi` | Dewan Sultan Ibrahim (DSI) | Parit Raja Main Campus | `1.8543, 103.0837` | Indoor (`isOutdoor: false`) |
| `dtmi` | Dewan Tunku Mahkota Ismail (DTMI) | Parit Raja Main Campus | `1.8560, 103.0825` | Indoor (`isOutdoor: false`) |
| `fsktm` | Faculty of Computer Science & IT (FSKTM) | Parit Raja Main Campus | `1.8595, 103.0872` | Indoor (`isOutdoor: false`) |
| `fkaab` | Faculty of Civil Engineering & Built Env. (FKAAB) | Parit Raja Main Campus | `1.8578, 103.0861` | Indoor (`isOutdoor: false`) |
| `stadium_uthm` | UTHM Stadium & Sports Field (Outdoor) | Parit Raja Main Campus | `1.8524, 103.0879` | **Outdoor (`isOutdoor: true`)** |
| `dataran_kawad` | UTHM Parade Square & Expo Grounds (Outdoor) | Parit Raja Main Campus | `1.8535, 103.0854` | **Outdoor (`isOutdoor: true`)** |
| `arkid_g3` | G3 Complex & Student Arcade Plaza (Outdoor) | Parit Raja Main Campus | `1.8569, 103.0858` | **Outdoor (`isOutdoor: true`)** |
| `pusat_kesihatan` | University Health Centre (PKU) | Parit Raja Main Campus | `1.8551, 103.0818` | Indoor (`isOutdoor: false`) |
| `pagoh_campus` | UTHM Pagoh Branch Campus Plaza (Outdoor) | Pagoh Higher Education Hub | `2.1481, 102.7336` | **Outdoor (`isOutdoor: true`)** |

*Fallback Heuristic (`UthmCatalog.resolveVenue`)*: Resolves exact `venueId` first; if missing on legacy jobs, fuzzy-matches free-text `venue` against known names/keywords (`stadium`/`padang`, `pagoh`, `fsktm`), and finally defaults to `perpustakaan_ta` so every job always renders a valid campus map pin.

### 7.2 Job Categories (8 Categories — Max 8 Preferred on Student Profile)
- `campus_event` — Campus Events & Ushering (*Acara Kampus & Petugas*)
- `academic_support` — Academic & Tutoring (*Akademik & Bimbingan*)
- `admin_office` — Admin & Counter Desk (*Pentadbiran & Kaunter*)
- `fnb_hospitality` — F&B & Booth Crew (*Makanan & Kru Gerai*)
- `media_creative` — Media, Photo & AV (*Media, Foto & AV*)
- `logistics_setup` — Logistics & Setup (*Logistik & Persiapan*)
- `it_technical` — IT & Digital Support (*Sokongan IT & Digital*)
- `community_outreach` — Sports & Community (*Sukan & Komuniti*)

### 7.3 Student Skills (12 Skills — Max 12 on Profile / Job Requirements)
- `communication` — Public Speaking & Communication (*Komunikasi & Pengacaraan*)
- `customer_service` — Counter & Guest Service (*Khidmat Pelanggan & Kaunter*)
- `registration` — Registration & Check-In (*Pendaftaran & Semakan Kehadiran*)
- `event_crew` — Event Crowd Control (*Kawalan Majlis & Acara*)
- `photography` — Photography & Videography (*Fotografi & Videografi*)
- `multimedia_av` — PA System & AV Technical (*Sistem PA & Teknikal AV*)
- `data_entry` — Data Entry & Office Docs (*Kemasukan Data & Dokumen*)
- `tutoring` — Peer Tutoring & Mentoring (*Bimbingan Rakan Sebaya*)
- `food_handling` — F&B & Booth Handling (*Pengendalian Makanan & Gerai*)
- `logistics` — Stage & Equipment Logistics (*Logistik Pentas & Peralatan*)
- `social_media` — Social Media & Poster Design (*Media Sosial & Rekaan*)
- `first_aid` — First Aid & Safety Marshal (*Pertolongan Cemas & Keselamatan*)

---

## 8. External Services & Interactive Multimedia Components

### 8.1 OpenStreetMap Integration (`JobExternalServicesCard`)
- Renders a 200px interactive `FlutterMap` centered on the resolved `UthmVenue` GPS coordinates (`initialZoom: 16.0`, pinch-zoom, drag, double-tap zoom) using `https://tile.openstreetmap.org/{z}/{x}/{y}.png` with `userAgentPackageName: 'com.siswaworks.app'` and attribution `© OpenStreetMap contributors`.
- **Offline Resilience:** If map tiles fail to load (`errorTileCallback`), overlays a clean fallback banner showing the exact UTHM GPS coordinates (`lat, lng`) without crashing. Also exposes `enableTileNetwork: false` for deterministic widget testing.

### 8.2 Open-Meteo Shift Weather Forecast (`OpenMeteoService`)
- **Indoor Optimization:** If `!venue.isOutdoor`, skips network calls and shows an *"Indoor Campus Venue — Weather-sheltered UTHM facility"* card.
- **Outdoor Forecast Query:** For outdoor venues (`stadium_uthm`, `dataran_kawad`, `arkid_g3`, `pagoh_campus`), checks that `startsAt` is within `[-6 hours, +15.5 days]` of `now` (returning `WeatherForecastStatus.outOfRange` otherwise), then queries:
  `GET https://api.open-meteo.com/v1/forecast?latitude=...&longitude=...&hourly=temperature_2m,precipitation_probability,weather_code&timezone=Asia/Kuala_Lumpur&forecast_days=16` (8-second timeout).
- **Shift-Window Aggregation:** Slices hourly arrays from `startMyt` across `(endMyt - startMyt).inHours.clamp(1, 12)` hours, computing average temperature (°C), maximum precipitation probability (%), and maximum WMO weather code.
- **Rain Advisory Threshold (`hasRainWarning`):** Triggered when `precipitationProbability >= 50` OR `weatherCode >= 51`, switching the card to amber and displaying an umbrella/raincoat/tent advisory for outdoor duty. Network failures return `WeatherForecastStatus.unavailable` with an inline **Retry** button.

### 8.3 Media Element 1 — Custom Vector & Particle Celebration Modal (`SuccessCelebrationDialog`)
- Triggered upon: (1) Student submitting a job application, (2) Organiser publishing a job post, and (3) Organiser activating Demo Premium.
- Driven by a 1350ms `AnimationController` with haptic feedback (`HapticFeedback.mediumImpact()`) and a custom `_CelebrationPainter` rendering 4 synchronized layers: expanding pulse ring, 20 rotating radial confetti shapes, `Curves.elasticOut` central badge, and a 2-segment progressive checkmark stroke, plus a **Replay** button.

### 8.4 Media Element 2 — Bundled MP4 Tutorial Video Player (`TutorialVideoScreen`)
- Accessible from the `?` (`Icons.help_outline`) AppBar button in both `StudentShell` and `OrganiserShell`, as well as both Profile tabs.
- Plays offline asset `assets/videos/siswaworks_tutorial.mp4` via `VideoPlayerController.asset` with scrubbing progress bar, **Play / Pause**, **Replay**, **`1.0x` / `1.5x` speed chip**, and **4 tap-to-seek chapters**:
  - `0:00` — *1. Timetable & Skills Setup*
  - `0:04` — *2. Recommended vs All Jobs Matching*
  - `0:08` — *3. OpenStreetMap Pins & Open-Meteo Weather*
  - `0:12` — *4. Organiser Review, Quota & Demo Premium*
- Gracefully catches host codec errors (e.g., Windows desktop without media codecs) and keeps the 4 chapter cards readable.

---

## 9. Cloud Firestore Data Schema & Security Rules (`firestore.rules`)

All client reads and writes are governed by `firestore.rules` (Rules v2, default deny-all fallback). Almost every write requires `isVerifiedUser()` (`request.auth != null && request.auth.token.email_verified == true`), strict key whitelisting (`hasOnlyAllowedFields`), server-timestamp equality (`== request.time`), and cross-document transactional post-conditions (`getAfter(...)`).

### Collection-by-Collection Reference

#### 1. `signup_intents/{uid}`
- **Purpose:** Locks the user's chosen `accountType` at email/password sign-up before email verification completes.
- **Fields:** `accountType` (`'individual' | 'organization'`, immutable).
- **Rules:** Owner `get` and `create` only (requires `sign_in_provider == 'password'` and `!exists(users/{uid})`). No updates or deletes.

#### 2. `users/{uid}`
- **Purpose:** Private owner-only user profile.
- **Fields:**
  - `displayName`: trimmed `string` (`0..80` chars on create; `1..80` chars required on update)
  - `accountType`: `'individual' | 'organization'` (immutable; must match `signup_intents/{uid}` if one exists)
  - `skillIds`: `list<string>` (`<= 12` items from `allowedSkillIds()`; must be `[]` on create; editable only when `accountType == 'individual'`)
  - `preferredCategoryIds`: `list<string>` (`<= 8` items from `allowedCategoryIds()`; must be `[]` on create; editable only when `accountType == 'individual'`)
  - `createdAt`: `timestamp` (`== request.time`, immutable)
  - `updatedAt`: `timestamp` (`== request.time`)
- **Rules:** Owner `get`, `create`, `update` only. `list` and `delete` are unconditionally denied (`false`) to prevent user scraping.

#### 3. `admins/{uid}`
- **Purpose:** Server-provisioned admin role marker.
- **Fields:** `role: 'organizationReviewer'`
- **Rules:** Owner `get` only; zero client writes (`create`/`update`/`delete` denied). Reviewer checks require `users/{uid}.accountType == 'individual'` AND `admins/{uid}.role == 'organizationReviewer'`.

#### 4. `organization_requests/{uid}` & Subcollection `documents/evidence`
- **Purpose:** Organiser verification dossier and approval state machine.
- **Parent Fields:** `officialName`, `organizationType`, `affiliation`, `representativeName`, `representativePosition` (strings `<= 160`), `status` (`'draft' | 'pending' | 'approved' | 'rejected'`), `revision` (monotonic `+1` int), `updatedAt` (`== request.time`), optional `evidenceName` (`string <= 200`), optional `submittedAt` (`== request.time` when `pending`), plus reviewer decision fields (`reviewedAt`, `reviewedBy`, `rejectionReason` `<= 500`).
- **Subcollection `documents/evidence` Fields:** `name` (`1..200` chars), `content` (`bytes <= 921,600` matching PDF Base64 prefix `'JVBERi[0-3].*'`), `revision` (must match parent `getAfter` revision while parent status is `'draft'`).
- **Rules:** Readable by organisation owner or by an admin `reviewer()` while `status == 'pending'`. Reviewers cannot review themselves (`request.auth.uid != uid`).

#### 5. `timetables/{uid}` & Subcollection `class_sessions/{sessionId}`
- **Purpose:** Student's weekly MYT class schedule and confirmation flag.
- **`timetables/{uid}` Fields:** `confirmed` (`bool`), `updatedAt` (`== request.time`).
- **`class_sessions/{sessionId}` Fields:** `courseCode` (`1..24` trimmed), `title` (`1..120` trimmed), `dayOfWeek` (`int 1..7`), `startMinute` (`int 0..1439`), `endMinute` (`int 1..1440`, `startMinute < endMinute`), `location` (`string 0..120`), `updatedAt` (`== request.time`).
- **Rules:** Restricted strictly to `isOwner(uid) && member('individual')`.

#### 6. `jobs/{jobId}`
- **Purpose:** Campus job postings across `draft` → `open` → `closed` lifecycle.
- **Core Fields:** `ownerOrgUid`, `status` (`'draft' | 'open' | 'closed'`), `title` (`<= 160`), `description` (`<= 2000`), `venue` (`<= 240`), `payAmountSen` (`int 0..1,000,000,000`), `payBasis` (`'hour' | 'shift'`), `currency` (`'MYR'`), `requiredCount` (`int 1..500`), `startsAt`, `endsAt`, `deadlineAt`, `revision`, `updatedAt`, `acceptedCount`, `applicantCount`.
- **Optional / Lifecycle Fields:** `venueId` (from `allowedVenueIds()`), `categoryId` (from `allowedCategoryIds()`), `requiredSkillIds` (from `allowedSkillIds()`), `organizerName` (`<= 160`), `isPremiumSnapshot` (`bool`), `publishedAt`, `publishedMonthKey` (`YYYY-MM` in MYT), `closedAt`, `lastAcceptedStudentId`.
- **Rules:**
  - **Read:** Organiser can read their own jobs (`draft`, `open`, `closed`); Students can read any job with `status == 'open'`.
  - **Create / Delete:** Organiser can create `draft` (`revision == 1`, zero counts) and delete only while `status == 'draft'`.
  - **4 Permitted Update Transitions:**
    1. *Student Apply Counter:* Student increments `applicantCount + 1` ONLY when paired transactionally (`getAfter`) with creating `applications/${jobId}_${studentUid}` while `intakeOpen(job)`.
    2. *Organiser Draft Revision:* Organiser edits draft fields with `revision + 1`.
    3. *Organiser Atomic Publish (`draft` → `open`):* Requires `orgActive(uid)`, non-empty fields, `payAmountSen > 0`, `request.time < deadlineAt <= startsAt < endsAt`, same MYT calendar date `(startsAt + 8h).date() == (endsAt + 8h).date()`, accurate `isPremiumSnapshot`, and paired `usageValid` increment on `monthly_usage/{uid}/months/{YYYY-MM}`.
    4. *Organiser Close (`open` → `closed`) or Paired Candidate Acceptance (`acceptedCount + 1` <= `requiredCount` paired via `lastAcceptedStudentId` with `applications/${jobId}_${sid}` transitioning `pending` → `accepted`)*.

#### 7. `applications/{jobId_studentUid}`
- **Purpose:** Student job applications and organiser hiring decisions.
- **Document ID Invariant:** Must equal `jobId + '_' + studentUid`.
- **Fields:** `jobId`, `studentId`, `ownerOrgUid`, `jobTitle` (must match `job.title`), `displayName` (must match `users/{studentUid}.displayName`), `skillIds` (must match `users/{studentUid}.skillIds`), `selectedExperienceSnapshot` (`[]`), `status` (`'pending' | 'accepted' | 'rejected'`), `submittedAt` (`== request.time`), optional `decidedAt` (`== request.time`).
- **Rules:** Students read/create their own applications (paired with `jobs/{jobId}.applicantCount + 1`); approved Organisers read applications for their jobs and update `pending` → `accepted` (paired with `jobs/{jobId}.acceptedCount + 1`) or `pending` → `rejected`.

#### 8. `monthly_usage/{uid}/months/{YYYY-MM}`
- **Purpose:** Tracks monthly published job count per organiser in MYT (`UTC+8`).
- **Fields:** `count` (`int`, `1..10` Free or `1..30` active Premium), `jobId` (last published job ID), `updatedAt` (`== request.time`).
- **Rules:** Owner `get`; `create`/`update` allowed only when paired atomically with a `draft` → `open` publish transition on `jobs/{jobId}`.

#### 9. `demo_orders/{orderId}` & 10. `organiser_plans/{uid}`
- **Purpose:** Non-payable academic e-commerce receipt and 30-day Demo Premium entitlement.
- **`demo_orders/{orderId}` Fields:** `ownerOrgUid`, `planId` (`'organiser_premium_30d'`), `amountSen` (`990`), `currency` (`'MYR'`), `paymentMethod` (`'fpx_demo' | 'siswapay_demo' | 'card_demo'`), `status` (`'simulated_paid'`), `isDemo` (`true`), `createdAt` (`== request.time`). Immutable (`update, delete: if false`).
- **`organiser_plans/{uid}` Fields:** `ownerOrgUid`, `tier` (`'premium'`), `monthlyQuota` (`30`), `lastOrderId`, `startsAt` (`== request.time`), `expiresAt` (`<= request.time + 31 days`), `updatedAt` (`== request.time`).
- **Rules:** Approved organisers create `demo_orders/{orderId}` and create/update `organiser_plans/{uid}` atomically in one transaction (`!exists(orderPath) && getAfter(orderPath)...`). Readable by the owning organiser and by students (so `StudentJobsTab` can verify live active Premium organisers for priority sorting).

---

## 10. Testing, Commands & Operational Caveats

### 10.1 Automated Test Suites
1. **Flutter Unit & Widget Tests (`test/` — 45 passing tests):**
   - `test/l10n_catalog_test.dart`: Verifies English/Malay ARB key parity.
   - `test/widget_test.dart`: First-use language dialog persistence, save failure retry, narrow display (`320x568`) & large text layout resilience.
   - `test/features/auth/*`: Email/password validation, `AuthController` race conditions, `FirebaseAuthRepository` error code sanitization, `LoginScreen` sign-in/sign-up/reset/Google cancellation flows, 200% text scaling with keyboard insets.
   - `test/features/jobs/job_matching_engine_test.dart`: MYT half-open interval clash detection, skill gap filtering, and Premium/preferred-category priority sorting.
   - `test/core/services/open_meteo_service_test.dart`: 16-day range checks, hourly temperature/rain aggregation, and offline graceful degradation.
   - `test/core/widgets/success_celebration_dialog_test.dart`: CustomPainter animation playback, replay, and dismissal.
2. **Firestore Emulator Security Rule Tests (`test/rules/` — 35 Node.js tests):**
   - Tests profile ownership, role immutability, cross-account denial, and collection invariants against local Firebase emulators.

### 10.2 Essential CLI Commands

```sh
# 1. Install dependencies & generate localization delegates
flutter pub get
flutter gen-l10n

# 2. Static analysis & Flutter unit/widget tests
flutter analyze
flutter test

# 3. Build standalone shareable Android APK (signed with debug keys by default)
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk

# 4. Run against LIVE Firebase (siswaworks)
flutter run

# 5. Run against LOCAL Firebase Emulators (debug mode only)
firebase emulators:start --only auth,firestore --project demo-siswaworks
flutter run --dart-define=USE_FIREBASE_EMULATORS=true

# 6. Deploy updated Firestore Security Rules to live Firebase
firebase deploy --only firestore:rules
```

### 10.3 Known Operational Caveats (Important for Teammates & AI Assistants)
1. **Google Sign-In on Android Requires SHA-1 Registration:** `android/app/google-services.json` currently contains only a Web OAuth client (`client_type: 3`) and no Android OAuth client (`client_type: 1`). Email/Password sign-up, verification, login, and password reset work immediately on Android APKs, whereas native Android **Continue with Google** will return unavailable until the signing keystore's SHA-1 fingerprint is added in Firebase Console and an updated `google-services.json` is downloaded.
2. **Release Signing Keystore:** `android/app/build.gradle.kts` currently signs `release` builds with `signingConfigs.getByName("debug")` for convenient teammate testing. Before publishing to Google Play Store, configure a dedicated upload keystore (`key.properties`).
3. **Admin Reviewer Provisioning:** Because `admins/{uid}` is strictly read-only from client apps for security, granting a student account Reviewer privileges (`organizationReviewer`) must be done in Firebase Console (or Emulator UI) by creating document `admins/<uid>` with field `role: "organizationReviewer"`.
4. **Catalog ID Sync:** Never add a new `venueId`, `categoryId`, or `skillId` in `lib/core/catalog/uthm_catalog.dart` without also adding that exact string ID to `allowedVenueIds()`, `allowedCategoryIds()`, or `allowedSkillIds()` in `firestore.rules` and deploying the updated rules.

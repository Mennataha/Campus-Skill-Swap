# Skill Link (SkillSwap)

**Repository:** https://github.com/Mennataha/Campus-Skill-Swap

**Campus Skill Swap** is a Flutter mobile app that lets university students exchange skills and knowledge. A student can learn a skill from a peer and, in return, teach others to earn **Campus Points**.

> Example: a student needs to learn Python. She searches for a tutor who teaches Python, books a session, and pays for it with Campus Points. When she teaches another student, she earns points back.

The goal is a campus community where students help each other, instead of learning being limited to lectures.

---

## Table of contents

1. [Campus Points system](#campus-points-system)
2. [Features and screens](#features-and-screens)
3. [Tech stack](#tech-stack)
4. [Packages used](#packages-used)
5. [Project structure](#project-structure)
6. [Architecture notes](#architecture-notes)
7. [Getting started](#getting-started)
8. [Troubleshooting](#troubleshooting)
9. [Team workflow](#team-workflow)
10. [Out of scope and roadmap](#out-of-scope-and-roadmap)

---

## Campus Points system

| Item | Value |
|---|---|
| Welcome points for a new user | **10 points** |
| Points earned for teaching | **2 points per teaching hour** |
| Tutor session price (sample data) | **10 points per hour** |

Note the difference between the two numbers: *teaching points* are what a student **earns** when teaching (2 per hour), while the *tutor session price* is what a student **pays** to book a tutor (10 per hour in the sample data).

A user's balance is stored in Firestore (`users/{uid}.pointsBalance`) and is shown live in the app.

---

## Features and screens

The project is split into four modules.

| Module | Screens |
|---|---|
| **Accounts / Profile** | Onboarding, Sign up, Log in, Skills setup, My profile, Edit profile |
| **Discovery** | Home, Find Tutors, Tutor Profile |
| **Sessions** | Request Session, Sessions Dashboard, Session Details |
| **Points & Ratings** | Points Wallet, Rate Session |

### Discovery module

- **Home** - live points balance, Campus Points card, upcoming session, recommended tutors (top rated), browse by skill (6 categories) and an "Offer Help" banner.
- **Find Tutors** - search by name, major or skill; filters (Rating 4.0+, Available this week); sorting (top rated, most reviewed, lowest price); loading skeleton, empty state and error state with retry; pull to refresh.
- **Tutor Profile** - verified badge, rating, hours taught, about, skills (with an *Expert* tag), weekly availability, student reviews, price per hour, the student's balance and a **Request Session** button.

### Navigation

`AppShell` (in `lib/core/navigation`) hosts the bottom navigation bar with four tabs: **Home, Find Tutors, Sessions, Profile**. Each tab keeps its state (`IndexedStack`). Any screen inside the shell can switch tabs:

```dart
AppShell.of(context)?.goToTab(AppTab.findTutors);
```

Detail screens (Tutor Profile, Points Wallet, Request Session...) are opened with `Navigator.push`.

---

## Tech stack

| Technology | Use |
|---|---|
| Flutter | Cross-platform UI framework |
| Dart | Programming language |
| Firebase Authentication | Email/password accounts |
| Cloud Firestore | Real-time NoSQL database |
| Git and GitHub | Version control, branches and pull requests |
| VS Code | Code editor |

---

## Packages used

Declared in `pubspec.yaml`:

| Package | Version | Purpose |
|---|---|---|
| `flutter` | SDK | UI framework |
| `flutter_web_plugins` | SDK | Lets Flutter plugins (Firebase) work on the web target |
| `cupertino_icons` | ^1.0.8 | iOS-style icons |
| `firebase_core` | ^5.1.0 | Initializes Firebase |
| `firebase_auth` | ^7.1.0 | Email/password authentication |
| `cloud_firestore` | ^7.2.0 | Cloud database with live updates |
| `google_sign_in` | ^7.2.0 | Google sign-in support (added by the accounts module) |

Development dependencies:

| Package | Version | Purpose |
|---|---|---|
| `flutter_test` | SDK | Widget and unit tests |
| `flutter_lints` | ^5.0.0 | Recommended lint rules (`flutter analyze`) |

Assets live in `assets/images/`.

---

## Project structure

The code is organized in layers: **presentation** (UI), **data** (Firebase and models) and **domain** (contracts and business logic), plus a **core** folder with everything shared.

```
lib/
├── main.dart                     # App entry point, Firebase initialization
├── firebase_options.dart         # Generated Firebase configuration
│
├── core/
│   ├── theme/                    # Colors, text styles, app theme
│   ├── navigation/               # App shell, bottom navigation
│   ├── widgets/                  # Reusable widgets shared by all features
│   └── utils/                    # Helpers and constants
│
├── presentation/                 # UI layer
│   ├── auth/                     # Onboarding, sign up, log in
│   │   ├── screens/
│   │   └── widgets/
│   │
│   ├── profile/                  # Skills setup, my profile, edit profile
│   │   ├── screens/
│   │   └── widgets/
│   │
│   ├── discovery/                # Home, Find Tutors, Tutor Profile
│   │   ├── screens/
│   │   └── widgets/
│   │
│   ├── sessions/                 # Request session, dashboard, details
│   │   ├── screens/
│   │   └── widgets/
│   │
│   └── points/                   # Points wallet, rate session
│       ├── screens/
│       └── widgets/
│
├── data/                         # Data layer
│   ├── models/                   # Data models (parsing from Firestore)
│   ├── datasources/              # Direct access to Firebase Auth / Firestore
│   ├── repositories/             # Repository implementations
│   └── services/                 # Auth and user services
│
└── domain/                       # Business layer
    ├── entities/                 # Plain Dart objects
    ├── repositories/             # Repository contracts (abstract classes)
    └── usecases/                 # Application actions
```

| Layer | Responsibility |
|---|---|
| `core` | Design system (theme), shared widgets, navigation shell and helpers used by every feature |
| `presentation` | Screens and widgets, grouped by feature (auth, profile, discovery, sessions, points) |
| `data` | Models, Firebase data sources, repository implementations and services |
| `domain` | Entities, repository contracts and use cases, independent of Flutter and Firebase |

Each feature in `presentation` has its own `screens/` and `widgets/` folders, so a member can work on one feature without touching the others.

---

## Architecture notes

- **Layered structure.** The UI (`presentation`) never talks to Firebase directly. It uses repository contracts from `domain`, and `data` provides the implementations. This keeps the data source replaceable without rebuilding the UI, for example when moving from sample data to Firestore.
- **Shared design system.** All colors, text styles and the theme come from `lib/core/theme`. Reusable widgets live in `lib/core/widgets`.
- **State management.** Screen-level state (search text, filters, loading) uses `setState`. Shared user data (name, points balance) is streamed from Firestore with `StreamBuilder` through `CurrentUserBuilder`, so a balance change appears everywhere automatically. The app is small and its state is mostly local, so no extra state-management package is needed. The repository layer keeps a later move to Provider, Riverpod or Bloc easy.
- **Why Firebase.** It is the backend the team planned from the start, it has an official Flutter integration (FlutterFire), Authentication and Firestore live updates are in one place, and the free Spark plan is enough for this project.

---

## Getting started

### Prerequisites

- **Git**
- **Flutter SDK 3.44 or newer** (developed with Flutter 3.50.1 and Dart 3.14). Check with `flutter --version`.
- **Chrome** (to run on the web) or an Android/iOS device or emulator.
- **VS Code** or Android Studio with the Flutter extension.
- An **internet connection** (the app talks to Firebase).

### Run the project

```bash
# 1. Clone the repository
git clone https://github.com/Mennataha/Campus-Skill-Swap.git
cd Campus-Skill-Swap

# 2. Install dependencies
flutter pub get

# 3. Check the code
flutter analyze

# 4. Run the app
flutter run -d chrome        # web
flutter run -d windows       # Windows desktop
flutter run                  # connected device or emulator
```

List the available devices with `flutter devices`.

### Firebase

The Firebase configuration (`lib/firebase_options.dart`) is already committed, so **you do not need to run `flutterfire configure`**. Running it again would register duplicate apps in the shared project.

To use your **own** Firebase project instead:

1. Create a project in the [Firebase console](https://console.firebase.google.com/).
2. Enable **Authentication** (Email/Password) and create a **Firestore** database.
3. Install the CLIs and configure the app:
   ```bash
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   firebase login
   flutterfire configure
   ```
4. Run `flutter pub get` and start the app.

> Firestore security rules are meant for development and must be tightened before any public release.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `Couldn't resolve the package 'flutter_web_plugins'` when running on Chrome | Make sure `pubspec.yaml` contains `flutter_web_plugins` with `sdk: flutter`, then run `flutter clean` and `flutter pub get`. |
| `flutter pub get` fails because of the SDK version | Upgrade Flutter with `flutter upgrade`. The lock file requires Flutter 3.44 or newer. |
| `Failed to parse lock file` after a Git merge | The file contains merge markers. Take the version from `main` (`git checkout --theirs pubspec.lock`) and run `flutter pub get`. |
| Android build fails with Gradle, AGP or Kotlin version errors | Flutter 3.50 requires Android Gradle Plugin 9.1.1+, Gradle 9.3.1+ and Kotlin Gradle Plugin 2.4.10+ (when applied). Update `android/settings.gradle.kts` and `android/gradle/wrapper/gradle-wrapper.properties`. See the [Flutter 3.50 breaking-change page](https://docs.flutter.dev/release/breaking-changes/android-build-tool-minimum-versions). |
| `LF will be replaced by CRLF` warnings on Windows | Harmless line-ending warnings from Git. |
| Firestore `permission-denied` | The Firestore security rules do not allow the request. Check the **Rules** tab in the Firebase console. |

---

## Team workflow

- `main` is the protected default branch. **No direct pushes to `main`.**
- Every member works on a feature branch (for example `feature/home-explore`) and opens a **pull request** when done.
- Before opening a PR, merge the latest `main` into your branch and resolve conflicts locally.
- Stage files by name (`git add path/to/file`) instead of `git add .`, so generated files and other members' files are not committed by accident.
- Run `flutter analyze` before every commit. The expected result is no errors.

Ownership: **Accounts / Profile**, **Discovery**, **Sessions** and **Points & Ratings** each have one owner.

---

## Out of scope and roadmap

Not part of the current scope:

- Chat feature
- Real video calls (the meeting link is a placeholder)
- Push notifications
- Real-money payments
- Admin dashboard
- Dark mode
- Multiple languages

Possible next steps:

- Production Firestore security rules
- Server-side filtering and pagination for tutors
- Deduct and award points inside a Firestore transaction
- Profile photos with Firebase Storage
- Automated tests

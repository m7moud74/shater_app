# Shater App

Flutter client for **Shater**, the parental-controlled coding platform for
children. This app is a native rebuild of the React web client and talks to the
existing Shater API.

![Shater home page](docs/screenshots/home.png)

## Screenshots

| Home | Mobile home |
| --- | --- |
| ![Home](docs/screenshots/home.png) | ![Mobile home](docs/screenshots/home-mobile.png) |

| Login | Sign up |
| --- | --- |
| ![Login](docs/screenshots/login.png) | ![Sign up](docs/screenshots/signup.png) |

| Forgot password | Reset password |
| --- | --- |
| ![Forgot password](docs/screenshots/forgot-password.png) | ![Reset password](docs/screenshots/reset-password.png) |

| Parental consent | Parent dashboard |
| --- | --- |
| ![Parental consent](docs/screenshots/parental-consent.png) | ![Parent dashboard](docs/screenshots/dashboard.png) |

| Create child profile | Profile ready |
| --- | --- |
| ![Create child profile](docs/screenshots/create-child.png) | ![Profile ready](docs/screenshots/child-created.png) |

| Dashboard (mobile) | Sidebar menu (mobile) |
| --- | --- |
| ![Dashboard on a phone](docs/screenshots/dashboard-mobile.png) | ![Sidebar menu open](docs/screenshots/dashboard-mobile-menu.png) |

| Create child (mobile) | Profile ready (mobile) |
| --- | --- |
| ![Create child on a phone](docs/screenshots/create-child-mobile.png) | ![Profile ready on a phone](docs/screenshots/child-created-mobile.png) |

| Login (mobile) | Home (mobile) |
| --- | --- |
| ![Login on a phone](docs/screenshots/login-mobile.png) | ![Home on a phone](docs/screenshots/home-mobile.png) |

## What is implemented

- Marketing home page (hero, why Shater, how it works, CTA, footer) with
  responsive desktop/mobile layouts.
- Sign up, email verification (6-digit OTP), login and logout.
- Forgot password with a resend countdown, plus reset password that accepts a
  full reset link or a bare token and shows a live password-strength meter.
- Parental consent driven by `GET /api/parent/approval-content` and submitted to
  `POST /api/parent/approval` (`approved` / `rejected`).
- Sidebar parent dashboard (Overview, My Children, Learning Progress,
  Subscription, Settings, Help) with progress/summary/activity cards.
- Child profiles from `/api/parent/children` with a dedicated create/edit page
  (name, birthdate, avatar picker, starting point) and a confirmation screen.
- Account summary cards, consent status and the three-children limit.
- Session persistence in the platform keychain / keystore, with a single-flight
  refresh-token retry on `401`, and logout from the sidebar or the Settings page
  (with a confirmation step that also revokes the refresh token).
- Session and parent-area state are managed with `flutter_bloc` (event-driven
  blocs and immutable `Equatable` states), with GoRouter redirects driven by the
  auth bloc stream.
- Friendly error mapping for the backend's ProblemDetails responses.

## Requirements

- Flutter 3.47+ / Dart 3.13+
- Access to the Shater API (production by default)

## Run

```bash
flutter pub get
flutter run -d chrome
```

Point the app at a local API:

```bash
flutter run -d chrome --dart-define=SHATER_API=http://localhost:6200
```

Android emulator:

```bash
flutter run --dart-define=SHATER_API=http://10.0.2.2:6200
```

## Quality checks

```bash
flutter analyze
flutter test
flutter build web --release
```

Regenerate the screenshots above (they are rendered from the real Flutter UI):

```bash
flutter test test/screenshots_test.dart --update-goldens
```

## Project layout

```
lib/
  core/          config, Dio client, secure token storage, theme, widgets
  features/
    auth/        login, signup, verify email, forgot/reset password
    consent/     parental consent screen
    dashboard/   parent dashboard + child profiles
    home/        marketing pages and legal info
    parent/      parent API repository, models, state
  router/        go_router configuration and auth redirects
  app.dart       MaterialApp shell
  main.dart      dependency wiring
```

## Study guide

See [STUDY_GUIDE.md](STUDY_GUIDE.md) for end-to-end flow diagrams covering the
boot sequence, the auth state machine, the single-flight 401 refresh, routing
guards and the parent/children data flow.

## API notes

- The backend does not expose a resend-verification endpoint yet. The verify
  screen calls `/api/auth/resend-verification` and shows a clear "not available"
  message when the API answers `404`; verification itself is fully live.
- Password reset emails depend on `PasswordReset:FrontendResetUrl` being set on
  the API host. When it is missing the API still answers `200` but no email is
  sent.
- Google sign-in is not offered by the backend, so the button shows a "coming
  soon" notice instead of failing silently.
- The children API stores only a nickname and a birthdate. The avatar picker and
  starting-point choice are visual for now; PIN/username protection will be
  added together with the kids app once the API supports it.
- Progress, weekly summary and achievement cards are wired to the dashboard
  layout but stay at zero until the learning endpoints exist.

## Store assets

The launcher icons are generated from the Shater mark:

```bash
python tool/make_icon.py
dart run flutter_launcher_icons
```

The source images live in `assets/images/` (`app_icon.png`,
`app_icon_foreground.png`).

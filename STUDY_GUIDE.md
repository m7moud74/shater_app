# Shater App — دليل المذاكرة والمخططات

المخططات مبنية على الكود الفعلي في الفرع `main` بعد commit
`aad2ea5 Migrate state management from Provider to flutter_bloc`.
المخططات بالإنجليزي (أوضح في العرض والطباعة)، والشرح بالعربي.

---

## 0) Layer map

```
presentation/            screens and widgets
  login, signup, verify, forgot, reset,
  consent, dashboard, create-child
        │
        │  BlocBuilder reads state
        │  context.read<Bloc>().command()
        ▼
state/                   AuthBloc, ParentBloc
  *Event (sealed)  ──►  handler  ──►  *State (immutable)
        │
        ▼
data/                    AuthRepository, ParentRepository
  returns models, or throws ApiException
        │
        ▼
core/network/            ApiClient (Dio)
  bearer token + 401 single-flight refresh + ApiException
        │
        ├──────────────► Shater API (ProblemDetails errors)
        │
        └──► core/storage/TokenStore (flutter_secure_storage)
```

Rule: the UI never talks to `ApiClient` or `TokenStore` directly. Every path
goes through a Bloc or a Repository. The only exception is `main.dart`, which is
the composition root.

---

## 1) Boot sequence

```
main()
├─ WidgetsFlutterBinding.ensureInitialized()
├─ tokenStore = TokenStore()
├─ apiClient  = ApiClient(baseUrl: AppConfig.apiBaseUrl)
├─ authRepo   = AuthRepository(apiClient)
├─ parentRepo = ParentRepository(apiClient)
├─ authBloc   = AuthBloc(apiClient, authRepo, tokenStore)
│     constructor wires:
│       api.tokenProvider  = () => state.tokens?.accessToken
│       api.refreshHandler = _refreshSession
│       api.onUnauthorized = _expireSession
├─ parentBloc = ParentBloc(parentRepo)
│
├─ await authBloc.initialize()        ← runs before runApp
│  └─ add(AuthStarted)
│     │
│     ├─ store.read() == null or isExpired
│     │  └─ store.clear() ──► state = guest
│     │
│     └─ valid session
│        ├─ store.readEmail()
│        ├─ state = authenticated
│        └─ needsRefresh?
│           ├─ POST /api/auth/refresh → store.write() → authenticated
│           └─ failed → store.clear() → guest
│
└─ runApp(
     MultiBlocProvider(
       providers: [AuthBloc.value, ParentBloc.value],
       child: ShaterApp(auth: authBloc),
     ),
   )
     └─ ShaterApp
        ├─ _refresh = GoRouterRefreshStream(authBloc.stream)
        ├─ _router  = buildRouter(authBloc, refreshListenable: _refresh)
        └─ MaterialApp.router(routerConfig: _router)
```

Why `await initialize()` before `runApp`? So the first frame, and therefore the
first redirect decision, already knows whether the parent is signed in. No
flash between `/login` and `/dashboard`.

---

## 2) Auth state machine

```
                      ┌───────────┐
                      │  unknown  │
                      └─────┬─────┘
          AuthStarted       │       AuthStarted
          (no/expired)      │       (valid session)
                ┌───────────┴───────────┐
                ▼                       ▼
          ┌───────────┐           ┌────────────────┐
          │   guest   │           │ authenticated  │
          └───────────┘           └────────────────┘
                │                         │
                │  login / verifyEmail ok │
                └────────────────────────►│
                                          │
                                          │  logout
                                          │  refresh failed
                                          │  401 unrecoverable
                                          ▼
                                    ┌───────────┐
                                    │   guest   │
                                    └───────────┘

  authenticated ──► authenticated    when refresh succeeds (new tokens)
```

| From | Event | Condition | To |
|---|---|---|---|
| unknown | AuthStarted | no tokens, or refresh token expired | guest |
| unknown | AuthStarted | valid tokens | authenticated |
| unknown | AuthStarted | valid tokens, refresh call failed | guest |
| guest | AuthLoginRequested | API success | authenticated |
| guest | AuthEmailVerificationRequested | OTP accepted | authenticated |
| authenticated | AuthRefreshRequested | refresh success | authenticated |
| authenticated | AuthRefreshRequested | refresh failed | guest |
| authenticated | AuthLogoutRequested | — | guest |
| authenticated | AuthSessionExpired | — | guest |

`isAuthenticated` is `status == authenticated && tokens != null`, not just the
enum, so a half-built state can never unlock protected routes.

---

## 3) Login flow

```
LoginScreen
├─ validate form
├─ setState(_submitting = true)
└─ await context.read<AuthBloc>().login(email, password, persist: rememberMe)
      │
      │  final c = Completer<void>()
      │  add(AuthLoginRequested(..., completer: c))
      │  await c.future                    ← UI waits here
      ▼
   AuthBloc._onLoginRequested
   ├─ AuthRepository.login()
   │    POST /api/auth/login  (noAuth: true, noRefresh: true)
   │      success → AuthTokens
   │      failure → ApiException
   ├─ _persist = event.persist
   │    persist true  → TokenStore.write(tokens, email)
   │    persist false → in-memory session only
   ├─ emit(AuthState.authenticated(tokens, email))
   └─ completer.complete()
      │
      ▼
   LoginScreen resumes
   ├─ success → context.go('/dashboard')
   │             └─ GoRouter redirect: loggedIn == true → allow
   └─ ApiException
      ├─ code == 'Auth.EmailNotVerified'
      │    └─ context.go('/verify-email?email=<addr>')
      └─ otherwise → inline error message
```

`verifyEmail` follows the same shape, but takes an `otp` and always persists the
session (`_persist = true`).

---

## 3b) Full journey: signup → verify → consent → dashboard

```
/signup
│  AuthBloc.register(...) ──► POST /api/auth/register
│  (no state emission: registering does not create a session)
▼
/verify-email?email=...
│  AuthBloc.verifyEmail(email, otp)
│    POST /api/auth/verify-email
│    success:
│      TokenStore.write(), emit(authenticated)
│      context.go('/parental-consent')
│    error.code == 'Auth.AlreadyVerified':
│      context.go('/login?email=...')
▼
/parental-consent          (protected: needs the fresh session)
│  ParentBloc.load()
│    GET /api/parent/approval-content
│    GET /api/parent/children
│  approve / reject ──► POST /api/parent/approval
│  state.approved updated
│  context.go('/dashboard')
▼
/dashboard
│  ParentBloc.load() again in a post-frame callback
│  RefreshIndicator ──► load()
│  Children tab ──► /dashboard/children
│                     └─ New ──► /dashboard/children/new
│                                 └─ addChild
│                                     └─ /dashboard/children/created
▼
logout ──► guest ──► redirect to /login
```

Talking point: `register` deliberately does not change the state, because the
backend returns a message and no tokens. The session really begins at
`verifyEmail`.

---

## 4) 401 and single-flight refresh

Scenario: three requests fire at the same moment with an expired access token.

```
[A] [B] [C]  ──►  Dio  ──►  API  ──►  401 x3
                                        │
                                        ▼
                          InterceptorsWrapper.onError
                                        │
                          is 401 and refreshHandler != null?
                            ├─ no  → handler.next(exception)
                            └─ yes → await (_refreshing ??= _runRefresh())
                                        │
                                        │  first caller creates the Future,
                                        │  the others await the same one
                                        ▼
                             AuthBloc._refreshSession()
                               add(AuthRefreshRequested)
                               await completer.future
                                        │
                                        ▼
                             POST /api/auth/refresh
                             (noAuth: true, noRefresh: true)
                                        │
                      ┌─────────────────┴─────────────────┐
                      ▼                                   ▼
                 success                              failure
        emit(authenticated(new tokens))      _clearSession() → guest
        (persist only if _persist)           completer(false)
        completer(true)                      onUnauthorized()
                      │                       └─► add(AuthSessionExpired)
                      ▼
        retry the original request with the new bearer token
          ├─ success → handler.resolve(response)   (caller sees 200)
          └─ failure → handler.next(retryException)
```

Why single-flight matters: if every request refreshed on its own, the app could
burn the refresh token (many APIs rotate or revoke on first use) and hit race
conditions. `_refreshing ??= _runRefresh()` guarantees one network call, and
`_refreshing = null` in `finally` lets the next expiry start a fresh one.

`noRefresh: true` is set on login, register, verify, refresh and password reset,
because a 401 there means bad credentials, not an expired session.

---

## 5) Logout and session expiry

```
UserChip / Settings ──► confirmLogout(context)
│  dialog "Log out?"
│  confirmed == true && context.mounted
▼
context.read<AuthBloc>().logout()
▼
AuthBloc._onLogoutRequested
├─ refreshToken != null?
│    POST /api/auth/logout   (revoke)
│    any error is swallowed: local logout must still succeed
├─ _clearSession()
│    TokenStore.clear()
│    emit(guest)
└─ completer.complete()
   │
   ▼
auth.stream ──► GoRouterRefreshStream ──► redirect
   └─ loggedIn == false
        └─ /dashboard is protected ──► /login
           (the shell also calls context.go('/login') directly)
```

`AuthSessionExpired` takes the same path (clear then guest) but without a network
call, because it is added by `ApiClient.onUnauthorized`.

---

## 6) Routing

```
GoRouter(initialLocation: '/')
  refreshListenable: GoRouterRefreshStream(auth.stream)
  └─ every emit → notifyListeners → redirect re-evaluates

redirect(location):
  loggedIn    = auth.state.isAuthenticated
  isProtected = location.startsWith('/dashboard')
                || location == '/parental-consent'

  isProtected && !loggedIn        → '/login'
  loggedIn && (/login or /signup) → '/dashboard'
  otherwise                       → null (allow)
```

Route map:

```
/                                   HomeScreen                     public
/login                              LoginScreen                    loggedIn -> /dashboard
/signup                             SignupScreen                   loggedIn -> /dashboard
/verify-email                       VerifyEmailScreen              public
/forgot-password                    ForgotPasswordScreen           public
/reset-password?email=&token=       ResetPasswordScreen            public
/parental-consent                   ParentalConsentScreen          protected
/dashboard                          DashboardScreen                protected
/dashboard/children                 DashboardScreen(children)      protected
/dashboard/children/new             CreateChildScreen              protected
/dashboard/children/created?name=   ChildCreatedScreen             protected
/dashboard/children/:childId/edit   CreateChildScreen              protected
```

Extra guard on the edit route:

```
state.extra is ChildProfile ?            → allow
ParentBloc.state.children contains id ?  → allow
otherwise                                → redirect '/dashboard'
```

---

## 7) Parent data flow

```
DashboardScreen.initState()
└─ addPostFrameCallback
   └─ context.read<ParentBloc>().load()
      ▼
   _onLoadRequested
   ├─ state.loading == true ? → ignore (prevents duplicate loads)
   ├─ emit(loading: true, clearError: true)
   └─ Future.wait([
        GET /api/parent/approval-content,
        GET /api/parent/children,
      ])                                ← in parallel
        ├─ success
        │    emit(content, children, loading: false,
        │         approved: children.isNotEmpty ? true : state.approved)
        ├─ ApiException
        │    emit(loading: false, error: exception.message)
        └─ other error
             emit(loading: false, error: 'Could not load your family profile.')
```

Child CRUD:

```
CreateChildScreen
├─ create: parent.addChild(nickname, birthdate)
│    POST /api/parent/children
│    state.children + child, sorted by nickname (case-insensitive)
│    approved = true        (children imply consent is on record)
│    returns ChildProfile → '/dashboard/children/created'
│
└─ update: parent.updateChild(childId, ...)
     PUT /api/parent/children/{id}
     replace the item in place, re-sort
     returns ChildProfile

Consent screen
├─ state.content == null && !loading → load()
├─ submitApproval(contentId, decision)
│    POST /api/parent/approval
│    approved = (status == approved)
└─ BlocBuilder redraws the buttons and status
```

Concurrency note: `load()` is guarded by `state.loading`, but `addChild` is not.
That is intentional — creating a child updates the list locally and should not
be blocked by a background refresh.

---

## 8) How a widget rebuilds

```
screen calls a bloc command
  │
  ▼
Bloc.add(event) ──► handler ──► emit(state')
                                   │
                     ┌─────────────┴──────────────┐
                     ▼                            ▼
             state stream                 completer.complete()
             ├─ BlocBuilder<AuthBloc>      └─ screen resumes:
             │    (buildWhen: email)           await / try / catch
             ├─ BlocBuilder<ParentBloc>        setState(_submitting)
             └─ GoRouterRefreshStream
                  notifyListeners → redirect
```

Because the state is immutable and `Equatable`, emitting an equal state does not
rebuild anything. That is what keeps the dashboard from flickering while a
refresh happens.

---

## 9) Study order

| # | File | Lines | Question it answers |
|---|---|---|---|
| 1 | `lib/main.dart` | 28 | Who owns what? |
| 2 | `lib/app.dart` | 29 | Router and stream lifecycle |
| 3 | `lib/router/app_router.dart` | 201 | Who can open which page? |
| 4 | `lib/core/network/api_client.dart` | 131 | Tokens and 401 handling |
| 5 | `lib/core/storage/token_store.dart` | 53 | Where the session is stored |
| 6 | `lib/features/auth/domain/auth_tokens.dart` | 32 | When to refresh |
| 7 | `lib/features/auth/data/auth_repository.dart` | 107 | Auth endpoints |
| 8 | `lib/features/auth/state/*` | 303 | Session lifecycle |
| 9 | `lib/features/parent/state/*` | 271 | Parent data lifecycle |
| 10 | `lib/features/parent/data/parent_repository.dart` | 83 | Consent + children API |
| 11 | `lib/features/dashboard/presentation/dashboard_screen.dart` | 804 | Consuming both blocs |
| 12 | `lib/features/dashboard/presentation/dashboard_shell.dart` | 417 | Shell, user chip, logout |
| 13 | `lib/features/consent/presentation/parental_consent_screen.dart` | 388 | Consent UI |
| 14 | `lib/features/dashboard/presentation/create_child_screen.dart` | 506 | Child CRUD UI |
| 15 | `lib/features/auth/presentation/*` | ~1,500 | The whole auth flow |

---

## 10) Discussion cheat sheet

**Why Bloc and not Cubit?**
The session has explicit, named moments: start, login, verify, refresh, logout,
expired. Events document intent and make the flow traceable and testable. The
`Completer` keeps screens on the familiar `await` style.

**Why do events carry a `Completer`?**
To separate "command" from "result". The Bloc owns the state, but the screen
still needs to know whether the call succeeded so it can show a snackbar or
navigate. The `Completer` is the bridge.

**What prevents a refresh storm?**
`ApiClient._refreshing ??= _runRefresh()`. It is single-flight: every concurrent
401 awaits the same `Future`, so only one network refresh happens.

**How is "Remember me = off" respected?**
The Bloc mirrors the choice in `_persist`. Refreshes only write to the store
when `_persist` is true, so an in-memory session never becomes persistent by
accident.

**What is the weakest part of the design?**
`initialize()` runs before `runApp` and may wait on a refresh over the network.
On a slow API that delays the first frame. A splash screen plus an `unknown`
state with a timeout would be better.

**What is missing?**
No unit tests for the blocs themselves, no DI container (manual wiring), the
home screen is 1,319 lines, and there is no offline cache.

**What happens when the refresh token itself expires?**
`_onRefreshRequested` sees `current.isExpired`, calls `_clearSession()`, and
completes with `false`. `onUnauthorized` then emits guest and the router
redirects to `/login`.

**How does the router know a login happened?**
`GoRouterRefreshStream(auth.stream)` wraps the stream in a `ChangeNotifier`,
because a `Bloc` is not a `Listenable`. Each emit triggers `notifyListeners`,
which re-runs redirects.

---

## 11) Commands

```bash
flutter run -d chrome
flutter test
flutter analyze
flutter test test/screenshots_test.dart --update-goldens
git show aad2ea5 --stat
```

---

## Appendix: Mermaid versions

GitHub renders these automatically, which helps when presenting the repo.

### A) Boot sequence

```mermaid
sequenceDiagram
    autonumber
    participant Main as main()
    participant Auth as AuthBloc
    participant Store as TokenStore
    participant API as Shater API
    participant Router as GoRouter

    Main->>Auth: AuthBloc(api, repo, store)
    Main->>Auth: await initialize()
    Auth->>Store: read()
    alt no session or refresh token expired
        Auth->>Store: clear()
        Auth-->>Main: state = guest
    else valid session
        Auth->>Store: readEmail()
        Auth-->>Main: state = authenticated
        opt access token needs refresh
            Auth->>API: POST /api/auth/refresh
            API-->>Auth: new tokens
            Auth->>Store: write(tokens)
            Auth-->>Main: state = authenticated
        end
    end
    Main->>Router: runApp + buildRouter(refreshListenable)
```

### B) Auth state machine

```mermaid
stateDiagram-v2
    [*] --> unknown
    unknown --> guest: start (no or expired session)
    unknown --> authenticated: start (valid session)
    guest --> authenticated: login succeeded
    guest --> authenticated: email verified
    authenticated --> authenticated: refresh succeeded
    authenticated --> guest: logout
    authenticated --> guest: refresh failed or session expired
```

### C) 401 single-flight refresh

```mermaid
sequenceDiagram
    autonumber
    participant Req as Requests A/B/C
    participant Client as ApiClient
    participant Bloc as AuthBloc
    participant API as Shater API

    Req->>API: requests with an expired access token
    API-->>Client: 401 for each request
    Note over Client: Dio error interceptor
    Client->>Bloc: refreshHandler() once (shared Future)
    Bloc->>API: POST /api/auth/refresh
    alt refresh succeeded
        API-->>Bloc: new tokens
        Bloc-->>Client: true
        Client->>API: retry original requests with the new token
        API-->>Req: 200
    else refresh failed
        Bloc-->>Client: false
        Bloc->>Bloc: clearSession() then state = guest
        Client->>Req: onUnauthorized then original 401
    end
```

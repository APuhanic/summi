# Google OAuth Authentication Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add Google OAuth login via self-hosted Supabase, with JWT validation on the Dart Frog backend and route guarding in the Flutter app.

**Architecture:** Supabase handles OAuth flow and token management. The Flutter app calls `supabase.auth.signInWithOAuth(OAuthProvider.google)`, watches `onAuthStateChange` via a Riverpod `StreamNotifier`, and guards routes with GoRouter's `redirect`. Dart Frog validates JWTs in middleware. An `AuthInterceptor` on Dio attaches Bearer tokens to API requests.

**Tech Stack:** supabase_flutter ^2.9.0, supabase_auth_ui (not needed — raw OAuth), dart_frog ^1.1.0, dart_jsonwebtoken, GoRouter ^15.1.2, Riverpod 3.x codegen

---

### Task 1: Supabase Local Infrastructure

> **Context:** Before any Flutter code, set up the self-hosted Supabase instance that auth depends on. Docker Desktop must be installed and running.

**Prerequisites:**
- Docker Desktop installed and running on Windows
- Supabase CLI installed (`npm install -g supabase` or `scoop install supabase`)

**Step 1: Install Supabase CLI**

Run:
```bash
npm install -g supabase
```
Expected: `supabase --version` prints version number.

**Step 2: Initialize Supabase in project root**

Run (from `D:\Projects\FinVault`):
```bash
supabase init
```
Expected: Creates `supabase/` directory with `config.toml`.

**Step 3: Start Supabase locally**

Run:
```bash
supabase start
```
Expected: Prints local URLs and keys:
- API URL: `http://127.0.0.1:54321`
- anon key: `eyJ...`
- service_role key: `eyJ...`
- Studio URL: `http://127.0.0.1:54323`

**Step 4: Configure Google OAuth provider**

1. Go to [Google Cloud Console](https://console.cloud.google.com/apis/credentials)
2. Create OAuth 2.0 Client ID (Web application)
3. Set authorized redirect URI to: `http://127.0.0.1:54321/auth/v1/callback`
4. Copy Client ID and Client Secret

**Step 5: Enable Google provider in Supabase config**

Edit `supabase/config.toml`:
```toml
[auth.external.google]
enabled = true
client_id = "env(GOOGLE_CLIENT_ID)"
secret = "env(GOOGLE_CLIENT_SECRET)"
redirect_uri = "http://127.0.0.1:54321/auth/v1/callback"
```

Create `.env` file in project root (already in `.gitignore`):
```env
GOOGLE_CLIENT_ID=your-client-id-here
GOOGLE_CLIENT_SECRET=your-client-secret-here
```

**Step 6: Restart Supabase with new config**

Run:
```bash
supabase stop && supabase start
```

**Step 7: Update dev config with real Supabase keys**

Edit `config/dev.json`:
```json
{
  "FLAVOR": "dev",
  "SUPABASE_URL": "http://127.0.0.1:54321",
  "SUPABASE_ANON_KEY": "<anon-key-from-supabase-start-output>",
  "DART_FROG_URL": "http://localhost:8080"
}
```

**Step 8: Commit**

```bash
git add supabase/config.toml config/dev.json .env
git commit -m "feat(auth): initialize local Supabase with Google OAuth config"
```

> **Note:** `.env` should be in `.gitignore`. Only commit `config.toml` (which references env vars) and `dev.json` (with placeholder or local keys).

---

### Task 2: Auth Feature Package — Scaffold

> **Context:** Create the `auth` feature package that holds the login screen and auth state providers. This follows the same pattern as other feature packages (accounts, budgets, etc.).

**Files:**
- Create: `packages/features/auth/pubspec.yaml`
- Create: `packages/features/auth/lib/auth.dart`
- Create: `packages/features/auth/lib/src/state/auth_provider.dart`
- Create: `packages/features/auth/lib/src/screens/login_screen.dart`
- Modify: `pubspec.yaml:19` (workspace — add auth)
- Modify: `app/pubspec.yaml` (add auth dependency)

**Step 1: Create auth package pubspec**

Create `packages/features/auth/pubspec.yaml`:
```yaml
name: auth
description: Authentication feature — Google OAuth via Supabase
publish_to: none
resolution: workspace

environment:
  sdk: ^3.11.1

dependencies:
  common:
    path: ../../common
  components:
    path: ../../components
  flutter:
    sdk: flutter
  flutter_riverpod: ^3.0.0
  riverpod_annotation: ^3.0.0
  supabase_flutter: ^2.9.0

dev_dependencies:
  build_runner: ^2.4.0
  flutter_test:
    sdk: flutter
  riverpod_generator: ^3.0.0
```

**Step 2: Create barrel export**

Create `packages/features/auth/lib/auth.dart`:
```dart
export 'src/screens/login_screen.dart';
export 'src/state/auth_provider.dart';
```

**Step 3: Add auth to workspace**

Edit `pubspec.yaml` — add to workspace list after `packages/features/settings`:
```yaml
  - packages/features/auth
```

Also add to melos packages (already covered by `packages/features/**` glob).

**Step 4: Add auth dependency to app**

Edit `app/pubspec.yaml` — add in dependencies (alphabetical):
```yaml
  auth:
    path: ../packages/features/auth
```

**Step 5: Run pub get**

Run (from project root):
```bash
dart pub get
```
Expected: Resolves without errors.

**Step 6: Commit**

```bash
git add packages/features/auth/pubspec.yaml packages/features/auth/lib/auth.dart pubspec.yaml app/pubspec.yaml
git commit -m "feat(auth): scaffold auth feature package"
```

---

### Task 3: Auth State Provider (AuthNotifier)

> **Context:** The core auth state management. A `StreamNotifier` that watches Supabase's `onAuthStateChange` and exposes a sealed `AuthState`. All other auth-dependent code reads from this provider.

**Files:**
- Create: `packages/features/auth/lib/src/state/auth_state.dart`
- Create: `packages/features/auth/lib/src/state/auth_provider.dart`
- Modify: `packages/features/auth/lib/auth.dart` (update exports)

**Step 1: Create AuthState sealed class**

Create `packages/features/auth/lib/src/state/auth_state.dart`:
```dart
import 'package:supabase_flutter/supabase_flutter.dart';

sealed class AuthState {
  const AuthState();
}

final class Authenticated extends AuthState {
  const Authenticated(this.session);
  final Session session;

  String get userId => session.user.id;
  String get accessToken => session.accessToken;
}

final class Unauthenticated extends AuthState {
  const Unauthenticated();
}
```

**Step 2: Create AuthNotifier provider**

Create `packages/features/auth/lib/src/state/auth_provider.dart`:
```dart
import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_state.dart';

part 'auth_provider.g.dart';

@Riverpod(keepAlive: true)
class AuthNotifier extends _$AuthNotifier {
  StreamSubscription<AuthState>? _subscription;

  @override
  AuthState build() {
    final supabase = Supabase.instance.client;
    final currentSession = supabase.auth.currentSession;

    _subscription = supabase.auth.onAuthStateChange.map((data) {
      final session = data.session;
      if (session != null) {
        return Authenticated(session) as AuthState;
      }
      return const Unauthenticated();
    }).listen((authState) {
      state = authState;
    });

    ref.onDispose(() => _subscription?.cancel());

    if (currentSession != null) {
      return Authenticated(currentSession);
    }
    return const Unauthenticated();
  }

  Future<void> signInWithGoogle() async {
    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'io.supabase.finvault://login-callback',
    );
  }

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
  }
}
```

**Step 3: Update barrel export**

Edit `packages/features/auth/lib/auth.dart`:
```dart
export 'src/screens/login_screen.dart';
export 'src/state/auth_provider.dart';
export 'src/state/auth_state.dart';
```

**Step 4: Run code generation**

Run (from `packages/features/auth`):
```bash
dart run build_runner build --delete-conflicting-outputs
```
Expected: Generates `auth_provider.g.dart` with `authProvider` (Riverpod 3.x strips "Notifier").

**Step 5: Verify generated provider name**

Read `packages/features/auth/lib/src/state/auth_provider.g.dart` and confirm it exports `authProvider` (not `authNotifierProvider`).

**Step 6: Commit**

```bash
git add packages/features/auth/lib/
git commit -m "feat(auth): add AuthNotifier with Supabase onAuthStateChange"
```

---

### Task 4: Login Screen

> **Context:** A simple, dedicated login screen with a "Sign in with Google" button. Minimal UI — one screen, one button, loading state.

**Files:**
- Create: `packages/features/auth/lib/src/screens/login_screen.dart`

**Step 1: Create LoginScreen**

Create `packages/features/auth/lib/src/screens/login_screen.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _loading = false;

  Future<void> _signIn() async {
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).signInWithGoogle();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sign in failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.account_balance_wallet,
                size: 80,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                'FinVault',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Personal finance tracking',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _loading ? null : _signIn,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login),
                  label: const Text('Sign in with Google'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

**Step 2: Verify the screen compiles**

Run (from `packages/features/auth`):
```bash
flutter analyze
```
Expected: No errors.

**Step 3: Commit**

```bash
git add packages/features/auth/lib/src/screens/login_screen.dart
git commit -m "feat(auth): add login screen with Google sign-in button"
```

---

### Task 5: AuthInterceptor for Dio

> **Context:** Attaches the Bearer token from the current Supabase session to every Dart Frog API request. Lives in the `api` package alongside the Dio provider.

**Files:**
- Create: `packages/api/lib/src/auth_interceptor.dart`
- Modify: `packages/api/lib/src/dio_provider.dart:9-20` (add interceptor)
- Modify: `packages/api/lib/api.dart` (export new file)

**Step 1: Create AuthInterceptor**

Create `packages/api/lib/src/auth_interceptor.dart`:
```dart
import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final session = Supabase.instance.client.auth.currentSession;
    if (session != null) {
      options.headers['Authorization'] = 'Bearer ${session.accessToken}';
    }
    handler.next(options);
  }
}
```

**Step 2: Add AuthInterceptor to Dio provider**

Edit `packages/api/lib/src/dio_provider.dart` — add the interceptor to the chain:

Replace the `dioClient` function body:
```dart
@Riverpod(keepAlive: true)
Dio dioClient(Ref ref) {
  return Dio(BaseOptions(
    baseUrl: AppConfig.dartFrogUrl,
    connectTimeout: AppConstants.apiTimeout,
    receiveTimeout: AppConstants.apiTimeout,
  ))
    ..interceptors.addAll([
      AuthInterceptor(),
      LogInterceptor(
        requestBody: AppConfig.isDev,
        responseBody: AppConfig.isDev,
      ),
    ]);
}
```

**Step 3: Add supabase_flutter dependency to api package**

Edit `packages/api/pubspec.yaml` — add to dependencies:
```yaml
  supabase_flutter: ^2.9.0
```

**Step 4: Export AuthInterceptor from barrel**

Edit `packages/api/lib/api.dart` — add line:
```dart
export 'src/auth_interceptor.dart';
```

**Step 5: Run pub get and verify**

Run:
```bash
dart pub get && flutter analyze
```
Expected: No errors.

**Step 6: Commit**

```bash
git add packages/api/lib/src/auth_interceptor.dart packages/api/lib/src/dio_provider.dart packages/api/lib/api.dart packages/api/pubspec.yaml
git commit -m "feat(auth): add AuthInterceptor to attach Bearer token on API requests"
```

---

### Task 6: Router Auth Guard (GoRouter redirect)

> **Context:** Wire auth state into GoRouter so unauthenticated users are redirected to `/login` and authenticated users skip the login page. The router watches `authProvider`.

**Files:**
- Modify: `app/lib/routing/router.dart` (add /login route + redirect)

**Step 1: Update router with auth redirect**

Replace entire `app/lib/routing/router.dart`:
```dart
import 'package:accounts/accounts.dart';
import 'package:auth/auth.dart';
import 'package:budgets/budgets.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:settings/settings.dart';
import 'package:transactions/transactions.dart';

import '../pages/dashboard_page.dart';
import '../shell/adaptive_shell.dart';

part 'router.g.dart';

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isAuthenticated = authState is Authenticated;
      final isLoginRoute = state.matchedLocation == '/login';

      if (!isAuthenticated && !isLoginRoute) return '/login';
      if (isAuthenticated && isLoginRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => AdaptiveShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: '/transactions',
            builder: (context, state) => const TransactionsScreen(),
          ),
          GoRoute(
            path: '/accounts',
            builder: (context, state) => const AccountsScreen(),
          ),
          GoRoute(
            path: '/budgets',
            builder: (context, state) => const BudgetsScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
}
```

**Step 2: Run code generation**

Run (from `app/`):
```bash
dart run build_runner build --delete-conflicting-outputs
```
Expected: Regenerates `router.g.dart`.

**Step 3: Verify**

Run:
```bash
flutter analyze
```
Expected: No errors.

**Step 4: Commit**

```bash
git add app/lib/routing/router.dart app/lib/routing/router.g.dart
git commit -m "feat(auth): add GoRouter redirect for auth-guarded routes"
```

---

### Task 7: Supabase Initialization in main.dart

> **Context:** Initialize Supabase before the app starts. Pass `SecureLocalStorage` for token persistence. The app must wait for both Supabase init and preferences before rendering.

**Files:**
- Modify: `app/lib/main.dart:10-14` (add Supabase.initialize)

**Step 1: Update main() function**

Replace `app/lib/main.dart`:
```dart
import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:local_storage/local_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'routing/router.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
    authOptions: const FlutterAuthClientOptions(
      localStorage: SecureLocalStorage(),
    ),
  );

  LocaleSettings.useDeviceLocale();
  runApp(TranslationProvider(child: const ProviderScope(child: FinVaultApp())));
}

class FinVaultApp extends ConsumerWidget {
  const FinVaultApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefsAsync = ref.watch(appPreferencesProvider);

    return switch (prefsAsync) {
      AsyncData() => _buildApp(context, ref),
      AsyncError(:final error) => MaterialApp(
          home: Scaffold(body: Center(child: Text('Failed to load: $error'))),
        ),
      _ => const MaterialApp(
          home: Scaffold(body: Center(child: CircularProgressIndicator())),
        ),
    };
  }

  Widget _buildApp(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: t.app.name,
      locale: TranslationProvider.of(context).flutterLocale,
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
```

**Step 2: Check that `SecureLocalStorage` is already exported from local_storage**

Read `packages/local_storage/lib/local_storage.dart` — it should already export `src/secure/secure_storage.dart`. Confirmed.

**Step 3: Add `supabase_flutter` to app pubspec if not already**

Check `app/pubspec.yaml` — `supabase_flutter: ^2.9.0` is already present. No changes needed.

**Step 4: Verify**

Run (from `app/`):
```bash
flutter analyze
```
Expected: No errors.

**Step 5: Commit**

```bash
git add app/lib/main.dart
git commit -m "feat(auth): initialize Supabase with SecureLocalStorage in main"
```

---

### Task 8: Dart Frog JWT Middleware

> **Context:** The Dart Frog backend needs to validate JWTs on protected routes. This middleware extracts the Bearer token, verifies it against the Supabase JWT secret, and rejects invalid requests with 401.

**Files:**
- Create: `backend/lib/middleware/auth_middleware.dart`
- Create: `backend/routes/_middleware.dart` (global middleware)
- Modify: `backend/pubspec.yaml` (add dart_jsonwebtoken)

**Step 1: Add dart_jsonwebtoken dependency**

Edit `backend/pubspec.yaml` — add to dependencies:
```yaml
  dart_jsonwebtoken: ^2.14.1
```

**Step 2: Create auth middleware**

Create `backend/lib/middleware/auth_middleware.dart`:
```dart
import 'package:dart_frog/dart_frog.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

/// Paths that do not require authentication.
const _publicPaths = <String>['/'];

Middleware authMiddleware() {
  return (handler) {
    return (context) async {
      final request = context.request;

      if (_publicPaths.contains(request.uri.path)) {
        return handler(context);
      }

      final authHeader = request.headers['Authorization'];
      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        return Response(statusCode: 401, body: 'Missing or invalid token');
      }

      final token = authHeader.substring(7);

      try {
        final jwtSecret = const String.fromEnvironment('SUPABASE_JWT_SECRET');
        final jwt = JWT.verify(token, SecretKey(jwtSecret));
        final userId = jwt.payload['sub'] as String?;

        if (userId == null) {
          return Response(statusCode: 401, body: 'Invalid token payload');
        }

        // Provide userId to downstream handlers
        return handler(context.provide<String>(() => userId));
      } catch (_) {
        return Response(statusCode: 401, body: 'Invalid or expired token');
      }
    };
  };
}
```

**Step 3: Create global middleware**

Create `backend/routes/_middleware.dart`:
```dart
import 'package:dart_frog/dart_frog.dart';

import '../lib/middleware/auth_middleware.dart';

Handler middleware(Handler handler) {
  return handler.use(authMiddleware());
}
```

> **Note:** The `_middleware.dart` in `routes/` applies to all routes. The welcome route (`/`) is in `_publicPaths` so it's excluded.

**Step 4: Run pub get for backend**

Run (from `backend/`):
```bash
dart pub get
```
Expected: Resolves without errors.

**Step 5: Verify backend compiles**

Run (from `backend/`):
```bash
dart analyze
```
Expected: No errors.

**Step 6: Commit**

```bash
git add backend/lib/middleware/auth_middleware.dart backend/routes/_middleware.dart backend/pubspec.yaml
git commit -m "feat(auth): add Dart Frog JWT validation middleware"
```

---

### Task 9: Sign Out from Settings

> **Context:** Add a sign-out button to the existing settings screen so users can log out.

**Files:**
- Modify: `packages/features/settings/lib/screens/settings_screen.dart` (add sign-out tile)
- Modify: `packages/features/settings/pubspec.yaml` (add auth dependency)

**Step 1: Add auth dependency to settings package**

Edit `packages/features/settings/pubspec.yaml` — add to dependencies:
```yaml
  auth:
    path: ../../auth
```

**Step 2: Add sign-out tile to SettingsScreen**

Edit `packages/features/settings/lib/screens/settings_screen.dart` — add import and ListTile.

Add import at top:
```dart
import 'package:auth/auth.dart';
```

Add a sign-out ListTile after the "About" tile (before the closing `]` of children):
```dart
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => ref.read(authProvider.notifier).signOut(),
          ),
```

**Step 3: Verify**

Run (from `packages/features/settings`):
```bash
flutter analyze
```
Expected: No errors.

**Step 4: Commit**

```bash
git add packages/features/settings/lib/screens/settings_screen.dart packages/features/settings/pubspec.yaml
git commit -m "feat(auth): add sign-out option to settings screen"
```

---

### Task 10: Deep Link Configuration (Android/Web)

> **Context:** Google OAuth redirects back to the app via deep link. Android needs intent filters, web works via redirect URL. iOS is out of scope for now.

**Files:**
- Modify: `app/android/app/src/main/AndroidManifest.xml` (add intent filter)
- Modify: `app/web/index.html` (if needed for web OAuth callback)

**Step 1: Add deep link intent filter to AndroidManifest**

Edit `app/android/app/src/main/AndroidManifest.xml` — inside the `<activity>` tag for `MainActivity`, add:
```xml
<intent-filter>
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data android:scheme="io.supabase.finvault" android:host="login-callback" />
</intent-filter>
```

**Step 2: Verify the redirect URI matches**

The `redirectTo` parameter in `AuthNotifier.signInWithGoogle()` is `io.supabase.finvault://login-callback`. This must match the `android:scheme` and `android:host` in the intent filter.

**Step 3: Commit**

```bash
git add app/android/app/src/main/AndroidManifest.xml
git commit -m "feat(auth): add Android deep link for OAuth callback"
```

---

### Task 11: End-to-End Verification

> **Context:** Verify the full auth flow works: Supabase running, app launches, shows login, Google OAuth works, redirects back, authenticated routes accessible.

**Step 1: Ensure Supabase is running**

Run:
```bash
supabase status
```
Expected: Shows running services with URLs and keys.

**Step 2: Start Dart Frog backend**

Run (from `backend/`):
```bash
dart_frog dev
```
Expected: Server running on `http://localhost:8080`.

**Step 3: Run the Flutter app**

Run (from `app/`):
```bash
flutter run -d chrome --dart-define-from-file=../config/dev.json
```
Expected: App launches, shows login screen (not dashboard).

**Step 4: Test sign-in flow**

1. Click "Sign in with Google"
2. Google OAuth consent screen appears
3. Authorize the app
4. Redirected back to app → dashboard loads

**Step 5: Test route guard**

1. While signed in, navigate to Settings
2. Click "Sign out"
3. App redirects to login screen
4. Try navigating to `/transactions` directly — should redirect to `/login`

**Step 6: Test API auth header**

Check Dart Frog logs — requests from authenticated app should include `Authorization: Bearer <jwt>`.

**Step 7: Final commit (if any test fixes needed)**

```bash
git add -A
git commit -m "fix(auth): address issues found during e2e verification"
```

---

## Summary of All New/Modified Files

| Action | File |
|--------|------|
| Create | `supabase/config.toml` |
| Create | `.env` (gitignored) |
| Create | `packages/features/auth/pubspec.yaml` |
| Create | `packages/features/auth/lib/auth.dart` |
| Create | `packages/features/auth/lib/src/state/auth_state.dart` |
| Create | `packages/features/auth/lib/src/state/auth_provider.dart` |
| Create | `packages/features/auth/lib/src/screens/login_screen.dart` |
| Create | `packages/api/lib/src/auth_interceptor.dart` |
| Create | `backend/lib/middleware/auth_middleware.dart` |
| Create | `backend/routes/_middleware.dart` |
| Modify | `pubspec.yaml` (workspace) |
| Modify | `app/pubspec.yaml` (add auth dep) |
| Modify | `app/lib/main.dart` (Supabase init) |
| Modify | `app/lib/routing/router.dart` (auth redirect) |
| Modify | `packages/api/lib/src/dio_provider.dart` (AuthInterceptor) |
| Modify | `packages/api/lib/api.dart` (export) |
| Modify | `packages/api/pubspec.yaml` (supabase dep) |
| Modify | `packages/features/settings/lib/screens/settings_screen.dart` (sign out) |
| Modify | `packages/features/settings/pubspec.yaml` (auth dep) |
| Modify | `backend/pubspec.yaml` (jwt dep) |
| Modify | `config/dev.json` (real Supabase keys) |
| Modify | `app/android/app/src/main/AndroidManifest.xml` (deep link) |

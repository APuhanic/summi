import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'auth_provider.g.dart';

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
    }).listen(
      (authState) {
        state = authState;
      },
      onError: (Object error, StackTrace stack) {
        state = const Unauthenticated();
      },
    );

    ref.onDispose(() => _subscription?.cancel());

    if (currentSession != null) {
      return Authenticated(currentSession);
    }
    return const Unauthenticated();
  }

  Future<void> signIn({required String email, required String password}) async {
    await Supabase.instance.client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signUp({required String email, required String password}) async {
    await Supabase.instance.client.auth.signUp(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
  }
}

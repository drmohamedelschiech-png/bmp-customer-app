
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerSessionState extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  String? _email;
  bool _loading = true;
  StreamSubscription<AuthState>? _authSubscription;

  String? get token =>
      _supabase.auth.currentSession?.accessToken;

  String? get email => _email;

  bool get isAuthenticated {
    final user = _supabase.auth.currentUser;
    return _supabase.auth.currentSession != null &&
        user?.emailConfirmedAt != null;
  }

  bool get isLoading => _loading;

  Future<void> restore() async {
    _email = _supabase.auth.currentUser?.email;

    await _authSubscription?.cancel();

    _authSubscription =
        _supabase.auth.onAuthStateChange.listen((data) {
      _email = data.session?.user.email;
      notifyListeners();
    });

    _loading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    _email = _supabase.auth.currentUser?.email;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
    _email = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}

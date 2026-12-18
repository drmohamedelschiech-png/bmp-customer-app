import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerSessionState extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  String? _email;
  bool _loading = true;

  String? get token => _supabase.auth.currentSession?.accessToken;
  String? get email => _email;
  bool get isAuthenticated => _supabase.auth.currentSession != null;
  bool get isLoading => _loading;

  Future<void> restore() async {
    _email = _supabase.auth.currentUser?.email;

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
}

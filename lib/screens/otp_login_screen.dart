
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerSessionState extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  String? _phone;
  bool _loading = true;

  String? get token => _supabase.auth.currentSession?.accessToken;

  String? get phone => _phone;

  bool get isAuthenticated =>
      _supabase.auth.currentSession != null;

  bool get isLoading => _loading;

  Future<void> restore() async {
    final user = _supabase.auth.currentUser;
    _phone = user?.phone;

    _supabase.auth.onAuthStateChange.listen((data) {
      _phone = data.session?.user.phone;
      notifyListeners();
    });

    _loading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    _phone = _supabase.auth.currentUser?.phone;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
    _phone = null;
    notifyListeners();
  }
}

import 'package:flutter/foundation.dart';
import '../services/session_storage.dart';

class CustomerSessionState extends ChangeNotifier {
  CustomerSessionState({SessionStorage? storage}) : _storage = storage ?? SessionStorage();
  final SessionStorage _storage;

  String? _token;
  String? _phone;
  bool _loading = true;

  String? get token => _token;
  String? get phone => _phone;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;
  bool get isLoading => _loading;

  Future<void> restore() async {
    _token = await _storage.readToken();
    _phone = await _storage.readPhone();
    _loading = false;
    notifyListeners();
  }

  Future<void> establish({required String token, required String phone}) async {
    await _storage.save(token: token, phone: phone);
    _token = token;
    _phone = phone;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _storage.clear();
    _token = null;
    _phone = null;
    notifyListeners();
  }
}

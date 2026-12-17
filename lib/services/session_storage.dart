import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionStorage {
  SessionStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _tokenKey = 'bmp_customer_access_token';
  static const _phoneKey = 'bmp_customer_phone';

  Future<void> save({required String token, required String phone}) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _phoneKey, value: phone);
  }

  Future<String?> readToken() => _storage.read(key: _tokenKey);
  Future<String?> readPhone() => _storage.read(key: _phoneKey);

  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _phoneKey);
  }
}

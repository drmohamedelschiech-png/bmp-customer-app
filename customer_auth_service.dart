import 'api_client.dart';
import 'session_storage.dart';

class CustomerAuthService {
  CustomerAuthService(this.api, {SessionStorage? storage})
      : _storage = storage ?? SessionStorage();

  final ApiClient api;
  final SessionStorage _storage;

  Future<void> requestOtp(String phone) async {
    await api.post('/auth/otp/request', {'phone': phone});
  }

  Future<String> verifyOtpAndSaveSession(String phone, String code) async {
    final result = await api.post('/auth/otp/verify', {'phone': phone, 'code': code});
    if (result is! Map) {
      throw ApiException('استجابة التحقق غير مكتملة: لم يصل رمز جلسة العميل.');
    }
    final token = (result['accessToken'] ?? result['access_token'] ?? result['token'])?.toString();
    if (token == null || token.isEmpty) {
      throw ApiException('تم استلام رد الخادم دون رمز جلسة صالح. لم يتم تسجيل الدخول.');
    }
    await _storage.save(token: token, phone: phone);
    return token;
  }
}

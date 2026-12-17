import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/customer_auth_service.dart';
import '../state/customer_session_state.dart';

class OtpLoginScreen extends StatefulWidget {
  const OtpLoginScreen({super.key, required this.session});
  final CustomerSessionState session;
  @override
  State<OtpLoginScreen> createState() => _OtpLoginScreenState();
}

class _OtpLoginScreenState extends State<OtpLoginScreen> {
  final phone = TextEditingController();
  final code = TextEditingController();
  bool codeSent = false;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    phone.dispose();
    code.dispose();
    super.dispose();
  }

  String normalizePhone(String value) {
    var p = value.replaceAll(RegExp(r'[^0-9+]'), '');
    if (p.startsWith('01') && p.length == 11) p = '+20${p.substring(1)}';
    if (p.startsWith('20') && !p.startsWith('+')) p = '+$p';
    return p;
  }

  Future<void> sendCode() async {
    final normalized = normalizePhone(phone.text.trim());
    if (!RegExp(r'^\+?[0-9]{10,15}$').hasMatch(normalized)) {
      setState(() => error = 'أدخل رقم هاتف صحيحًا مع كود الدولة أو بصيغة 01xxxxxxxxx.');
      return;
    }
    if (!ApiConfig.isConfigured) {
      setState(() => error = 'خادم BMP غير مضبوط بعد. لن يتم إرسال رسالة SMS في هذه النسخة.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      await CustomerAuthService(ApiClient()).requestOtp(normalized);
      if (mounted) setState(() => codeSent = true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => error = e.statusCode == 503
            ? 'خدمة OTP لم يتم تفعيلها على الخادم بعد.'
            : e.message);
      }
    } catch (_) {
      setState(() => error = 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> verifyCode() async {
    final normalized = normalizePhone(phone.text.trim());
    if (!RegExp(r'^[0-9]{4,8}$').hasMatch(code.text.trim())) {
      setState(() => error = 'أدخل رمز التحقق المكوّن من 4 إلى 8 أرقام.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      final token = await CustomerAuthService(ApiClient()).verifyOtpAndSaveSession(normalized, code.text.trim());
      await widget.session.establish(token: token, phone: normalized);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => error = e.statusCode == 503
            ? 'التحقق من OTP غير مفعّل على الخادم بعد.'
            : e.message);
      }
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر الاتصال بالخادم. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تسجيل الدخول')),
    body: ListView(padding: const EdgeInsets.all(22), children: [
      const SizedBox(height: 18),
      const Icon(Icons.verified_user_outlined, size: 58, color: Color(0xFFC6A15B)),
      const SizedBox(height: 18),
      const Text('حسابك في BMP', textAlign: TextAlign.center,
        style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: Color(0xFF10213D))),
      const SizedBox(height: 8),
      const Text('استخدم رقم هاتفك لتسجيل الدخول أو إنشاء حساب جديد.',
        textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, height: 1.6)),
      const SizedBox(height: 26),
      TextField(controller: phone, enabled: !codeSent, keyboardType: TextInputType.phone,
        decoration: const InputDecoration(labelText: 'رقم الهاتف', hintText: '01xxxxxxxxx', prefixIcon: Icon(Icons.phone_android))),
      if (codeSent) ...[
        const SizedBox(height: 14),
        TextField(controller: code, keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'رمز التحقق OTP', prefixIcon: Icon(Icons.password))),
      ],
      if (error != null) ...[
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFFEEEE), borderRadius: BorderRadius.circular(12)),
          child: Text(error!, style: const TextStyle(color: Color(0xFF9E3B3B), height: 1.5))),
      ],
      const SizedBox(height: 18),
      SizedBox(height: 50, child: FilledButton(
        onPressed: busy ? null : (codeSent ? verifyCode : sendCode),
        child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : Text(codeSent ? 'تحقق من الرمز' : 'إرسال رمز التحقق'),
      )),
      if (codeSent) TextButton(onPressed: busy ? null : () => setState(() { codeSent = false; code.clear(); error = null; }), child: const Text('تغيير رقم الهاتف')),
      const SizedBox(height: 16),
      Text(ApiConfig.isConfigured ? 'عنوان الخادم مضبوط.' : 'وضع التطوير: لم يتم ضبط عنوان الخادم بعد.',
        textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.black45)),
    ]),
  );
}

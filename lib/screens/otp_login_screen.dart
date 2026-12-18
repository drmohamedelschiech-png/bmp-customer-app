
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/customer_session_state.dart';

class OtpLoginScreen extends StatefulWidget {
  const OtpLoginScreen({
    super.key,
    required this.session,
  });

  final CustomerSessionState session;

  @override
  State<OtpLoginScreen> createState() => _OtpLoginScreenState();
}

class _OtpLoginScreenState extends State<OtpLoginScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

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

    if (p.startsWith('01') && p.length == 11) {
      p = '+20${p.substring(1)}';
    } else if (p.startsWith('20') && !p.startsWith('+')) {
      p = '+$p';
    }

    return p;
  }

  Future<void> sendCode() async {
    final normalized = normalizePhone(phone.text.trim());

    if (!RegExp(r'^\+[0-9]{10,15}$').hasMatch(normalized)) {
      setState(() {
        error = 'أدخل رقم هاتف صحيحًا مثل 01xxxxxxxxx.';
      });
      return;
    }

    setState(() {
      busy = true;
      error = null;
    });

    try {
      await supabase.auth.signInWithOtp(
        phone: normalized,
      );

      if (mounted) {
        setState(() {
          codeSent = true;
        });
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'تعذر إرسال رمز التحقق. حاول مرة أخرى.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Future<void> verifyCode() async {
    final normalized = normalizePhone(phone.text.trim());
    final otp = code.text.trim();

    if (!RegExp(r'^[0-9]{4,8}$').hasMatch(otp)) {
      setState(() {
        error = 'أدخل رمز التحقق الصحيح.';
      });
      return;
    }

    setState(() {
      busy = true;
      error = null;
    });

    try {
      await supabase.auth.verifyOTP(
        phone: normalized,
        token: otp,
        type: OtpType.sms,
      );

      await widget.session.refresh();

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'تعذر التحقق من الرمز. حاول مرة أخرى.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تسجيل الدخول'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const SizedBox(height: 18),

          const Icon(
            Icons.verified_user_outlined,
            size: 58,
            color: Color(0xFFC6A15B),
          ),

          const SizedBox(height: 18),

          const Text(
            'حسابك في BMP',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: Color(0xFF10213D),
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'استخدم رقم هاتفك لتسجيل الدخول أو إنشاء حساب جديد.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black54,
              height: 1.6,
            ),
          ),

          const SizedBox(height: 26),

          TextField(
            controller: phone,
            enabled: !codeSent && !busy,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'رقم الهاتف',
              hintText: '01xxxxxxxxx',
              prefixIcon: Icon(Icons.phone_android),
            ),
          ),

          if (codeSent) ...[
            const SizedBox(height: 14),

            TextField(
              controller: code,
              enabled: !busy,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'رمز التحقق OTP',
                prefixIcon: Icon(Icons.password),
              ),
            ),
          ],

          if (error != null) ...[
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEEE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                error!,
                style: const TextStyle(
                  color: Color(0xFF9E3B3B),
                  height: 1.5,
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),

          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: busy
                  ? null
                  : (codeSent ? verifyCode : sendCode),
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      codeSent
                          ? 'تحقق من الرمز'
                          : 'إرسال رمز التحقق',
                    ),
            ),
          ),

          if (codeSent)
            TextButton(
              onPressed: busy
                  ? null
                  : () {
                      setState(() {
                        codeSent = false;
                        code.clear();
                        error = null;
                      });
                    },
              child: const Text('تغيير رقم الهاتف'),
            ),

          const SizedBox(height: 16),

          const Text(
            'تسجيل الدخول محمي بواسطة Supabase.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Colors.black45,
            ),
          ),
        ],
      ),
    );
  }
}

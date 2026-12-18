
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/customer_session_state.dart';

enum AuthMode {
  login,
  register,
  verifySignup,
  recovery,
  verifyRecovery,
  newPassword,
}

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

  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  final code = TextEditingController();

  AuthMode mode = AuthMode.login;

  bool busy = false;
  bool obscurePassword = true;

  String? error;
  String? message;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    code.dispose();
    super.dispose();
  }

  bool validEmail(String value) {
    return RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    ).hasMatch(value.trim());
  }

  void changeMode(AuthMode value) {
    setState(() {
      mode = value;
      error = null;
      message = null;
      code.clear();
      password.clear();
      confirmPassword.clear();
    });
  }

  Future<void> finishLogin() async {
    await widget.session.refresh();

    if (!mounted) return;

    Navigator.of(context).pop(true);
  }

  Future<void> login() async {
    if (!validEmail(email.text)) {
      setState(() => error = 'أدخل بريدًا إلكترونيًا صحيحًا.');
      return;
    }

    if (password.text.isEmpty) {
      setState(() => error = 'أدخل كلمة المرور.');
      return;
    }

    setState(() {
      busy = true;
      error = null;
      message = null;
    });

    try {
      await supabase.auth.signInWithPassword(
        email: email.text.trim(),
        password: password.text,
      );

      if (supabase.auth.currentUser?.emailConfirmedAt == null) {
        await supabase.auth.signOut();
        throw const AuthException(
          'يرجى تأكيد بريدك الإلكتروني أولًا.',
        );
      }

      await finishLogin();
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'تعذر تسجيل الدخول. حاول مرة أخرى.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> register() async {
    if (!validEmail(email.text)) {
      setState(() => error = 'أدخل بريدًا إلكترونيًا صحيحًا.');
      return;
    }

    if (password.text.length < 8) {
      setState(() => error = 'كلمة المرور يجب ألا تقل عن 8 أحرف.');
      return;
    }

    if (password.text != confirmPassword.text) {
      setState(() => error = 'كلمتا المرور غير متطابقتين.');
      return;
    }

    setState(() {
      busy = true;
      error = null;
      message = null;
    });

    try {
      final response = await supabase.auth.signUp(
        email: email.text.trim(),
        password: password.text,
      );

      if (response.session != null) {
        await finishLogin();
      } else {
        if (!mounted) return;

        setState(() {
          mode = AuthMode.verifySignup;
          message =
              'تم إنشاء الحساب. افتح بريدك الإلكتروني وأدخل رمز التأكيد المرسل إليك.';
        });
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'تعذر إنشاء الحساب. حاول مرة أخرى.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> verifyCode(OtpType type) async {
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code.text.trim())) {
      setState(() => error = 'أدخل رمز التحقق المكوّن من 6 أرقام.');
      return;
    }

    setState(() {
      busy = true;
      error = null;
    });

    try {
      await supabase.auth.verifyOTP(
        email: email.text.trim(),
        token: code.text.trim(),
        type: type,
      );

      if (type == OtpType.signup) {
        await finishLogin();
      } else {
        if (!mounted) return;

        setState(() {
          mode = AuthMode.newPassword;
          code.clear();
          message = 'تم التحقق من بريدك. اختر كلمة مرور جديدة.';
        });
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'تعذر التحقق من الرمز. حاول مرة أخرى.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> sendRecoveryCode() async {
    if (!validEmail(email.text)) {
      setState(() => error = 'أدخل البريد الإلكتروني المسجل.');
      return;
    }

    setState(() {
      busy = true;
      error = null;
      message = null;
    });

    try {
      await supabase.auth.resetPasswordForEmail(
        email.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        mode = AuthMode.verifyRecovery;
        message =
            'إذا كان البريد مسجلًا، ستصلك رسالة استعادة. أدخل رمز الاستعادة الموجود بها.';
      });
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'تعذر إرسال رسالة الاستعادة.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> updatePassword() async {
    if (password.text.length < 8) {
      setState(() => error = 'كلمة المرور يجب ألا تقل عن 8 أحرف.');
      return;
    }

    if (password.text != confirmPassword.text) {
      setState(() => error = 'كلمتا المرور غير متطابقتين.');
      return;
    }

    setState(() {
      busy = true;
      error = null;
    });

    try {
      await supabase.auth.updateUser(
        UserAttributes(password: password.text),
      );

      await finishLogin();
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'تعذر تحديث كلمة المرور.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String get title {
    switch (mode) {
      case AuthMode.login:
        return 'تسجيل الدخول';
      case AuthMode.register:
        return 'إنشاء حساب جديد';
      case AuthMode.verifySignup:
        return 'تأكيد البريد الإلكتروني';
      case AuthMode.recovery:
        return 'استعادة كلمة المرور';
      case AuthMode.verifyRecovery:
        return 'التحقق من البريد';
      case AuthMode.newPassword:
        return 'كلمة مرور جديدة';
    }
  }

  Widget buildPasswordField({
    required TextEditingController controller,
    required String label,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscurePassword,
      enabled: !busy,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          onPressed: () {
            setState(() {
              obscurePassword = !obscurePassword;
            });
          },
          icon: Icon(
            obscurePassword
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final needsPassword = mode == AuthMode.login ||
        mode == AuthMode.register ||
        mode == AuthMode.newPassword;

    final needsConfirm = mode == AuthMode.register ||
        mode == AuthMode.newPassword;

    final needsCode = mode == AuthMode.verifySignup ||
        mode == AuthMode.verifyRecovery;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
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
          Text(
            mode == AuthMode.login
                ? 'سجل دخولك بالبريد الإلكتروني وكلمة المرور.'
                : 'خدمات BMP Pharmacies في حساب واحد.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.black54,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 26),

          TextField(
            controller: email,
            enabled: !busy &&
                mode != AuthMode.verifySignup &&
                mode != AuthMode.verifyRecovery &&
                mode != AuthMode.newPassword,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'البريد الإلكتروني',
              hintText: 'name@example.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),

          if (needsPassword) ...[
            const SizedBox(height: 14),
            buildPasswordField(
              controller: password,
              label: mode == AuthMode.newPassword
                  ? 'كلمة المرور الجديدة'
                  : 'كلمة المرور',
            ),
          ],

          if (needsConfirm) ...[
            const SizedBox(height: 14),
            buildPasswordField(
              controller: confirmPassword,
              label: 'تأكيد كلمة المرور',
            ),
          ],

          if (needsCode) ...[
            const SizedBox(height: 14),
            TextField(
              controller: code,
              enabled: !busy,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'رمز التحقق',
                hintText: '000000',
                prefixIcon: Icon(Icons.password),
              ),
            ),
          ],

          if (message != null) ...[
            const SizedBox(height: 12),
            Text(
              message!,
              style: const TextStyle(
                color: Color(0xFF28764A),
                height: 1.5,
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
                  : switch (mode) {
                      AuthMode.login => login,
                      AuthMode.register => register,
                      AuthMode.verifySignup =>
                        () => verifyCode(OtpType.signup),
                      AuthMode.recovery => sendRecoveryCode,
                      AuthMode.verifyRecovery =>
                        () => verifyCode(OtpType.recovery),
                      AuthMode.newPassword => updatePassword,
                    },
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      switch (mode) {
                        AuthMode.login => 'تسجيل الدخول',
                        AuthMode.register => 'إنشاء الحساب',
                        AuthMode.verifySignup => 'تأكيد البريد',
                        AuthMode.recovery => 'إرسال رسالة الاستعادة',
                        AuthMode.verifyRecovery => 'تحقق من الرمز',
                        AuthMode.newPassword => 'حفظ كلمة المرور',
                      },
                    ),
            ),
          ),

          const SizedBox(height: 12),

          if (mode == AuthMode.login) ...[
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.recovery),
              child: const Text('نسيت كلمة المرور؟'),
            ),
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.register),
              child: const Text('ليس لديك حساب؟ إنشاء حساب جديد'),
            ),
          ],

          if (mode == AuthMode.register)
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.login),
              child: const Text('لديك حساب بالفعل؟ تسجيل الدخول'),
            ),

          if (mode == AuthMode.recovery)
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.login),
              child: const Text('العودة لتسجيل الدخول'),
            ),

          if (mode == AuthMode.verifySignup ||
              mode == AuthMode.verifyRecovery)
            TextButton(
              onPressed: busy
                  ? null
                  : () {
                      setState(() {
                        mode = mode == AuthMode.verifySignup
                            ? AuthMode.register
                            : AuthMode.recovery;
                        code.clear();
                        error = null;
                        message = null;
                      });
                    },
              child: const Text('العودة'),
            ),

          const SizedBox(height: 16),
          const Text(
            'حسابك محمي بواسطة Supabase.',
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
        const SizedBox(height: 14),
            TextField(
              controller: code,
              enabled: !busy,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'رمز التحقق',
                hintText: '000000',
                prefixIcon: Icon(Icons.password),
              ),
            ),
          ],

          if (message != null) ...[
            const SizedBox(height: 12),
            Text(
              message!,
              style: const TextStyle(
                color: Color(0xFF28764A),
                height: 1.5,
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
                  : switch (mode) {
                      AuthMode.login => login,
                      AuthMode.register => register,
                      AuthMode.verifySignup =>
                        () => verifyCode(OtpType.signup),
                      AuthMode.recovery => sendRecoveryCode,
                      AuthMode.verifyRecovery =>
                        () => verifyCode(OtpType.recovery),
                      AuthMode.newPassword => updatePassword,
                    },
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      switch (mode) {
                        AuthMode.login => 'تسجيل الدخول',
                        AuthMode.register => 'إنشاء الحساب',
                        AuthMode.verifySignup => 'تأكيد البريد',
                        AuthMode.recovery => 'إرسال رسالة الاستعادة',
                        AuthMode.verifyRecovery => 'تحقق من الرمز',
                        AuthMode.newPassword => 'حفظ كلمة المرور',
                      },
                    ),
            ),
          ),

          const SizedBox(height: 12),

          if (mode == AuthMode.login) ...[
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.recovery),
              child: const Text('نسيت كلمة المرور؟'),
            ),
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.register),
              child: const Text('ليس لديك حساب؟ إنشاء حساب جديد'),
            ),
          ],

          if (mode == AuthMode.register)
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.login),
              child: const Text('لديك حساب بالفعل؟ تسجيل الدخول'),
            ),

          if (mode == AuthMode.recovery)
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.login),
              child: const Text('العودة لتسجيل الدخول'),
            ),

          if (mode == AuthMode.verifySignup ||
              mode == AuthMode.verifyRecovery)
            TextButton(
              onPressed: busy
                  ? null
                  : () {
                      setState(() {
                        mode = mode == AuthMode.verifySignup
                            ? AuthMode.register
                            : AuthMode.recovery;
                        code.clear();
                        error = null;
                        message = null;
                      });
                    },
              child: const Text('العودة'),
            ),

          const SizedBox(height: 16),
          const Text(
            'حسابك محمي بواسطة Supabase.',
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
   if (needsCode) ...[
            const SizedBox(height: 14),
            TextField(
              controller: code,
              enabled: !busy,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'رمز التحقق',
                hintText: '000000',
                prefixIcon: Icon(Icons.password),
              ),
            ),
          ],

          if (message != null) ...[
            const SizedBox(height: 12),
            Text(
              message!,
              style: const TextStyle(
                color: Color(0xFF28764A),
                height: 1.5,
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
                  : switch (mode) {
                      AuthMode.login => login,
                      AuthMode.register => register,
                      AuthMode.verifySignup => verifySignup,
                      AuthMode.recovery => sendRecoveryCode,
                      AuthMode.verifyRecovery =>
                        () => verifyPhoneCode(OtpType.sms),
                      AuthMode.newPassword => updatePassword,
                    },
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      switch (mode) {
                        AuthMode.login => 'تسجيل الدخول',
                        AuthMode.register => 'إنشاء الحساب',
                        AuthMode.verifySignup => 'تأكيد الحساب',
                        AuthMode.recovery => 'إرسال رمز الاستعادة',
                        AuthMode.verifyRecovery => 'تحقق من الرمز',
                        AuthMode.newPassword => 'حفظ كلمة المرور',
                      },
                    ),
            ),
          ),

          const SizedBox(height: 12),

          if (mode == AuthMode.login) ...[
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.recovery),
              child: const Text('نسيت كلمة المرور؟'),
            ),
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.register),
              child: const Text('ليس لديك حساب؟ إنشاء حساب جديد'),
            ),
          ],

          if (mode == AuthMode.register)
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.login),
              child: const Text('لديك حساب بالفعل؟ تسجيل الدخول'),
            ),

          if (mode == AuthMode.recovery)
            TextButton(
              onPressed: busy
                  ? null
                  : () => changeMode(AuthMode.login),
              child: const Text('العودة لتسجيل الدخول'),
            ),

          if (mode == AuthMode.verifySignup ||
              mode == AuthMode.verifyRecovery)
            TextButton(
              onPressed: busy
                  ? null
                  : () {
                      setState(() {
                        mode = mode == AuthMode.verifySignup
                            ? AuthMode.register
                            : AuthMode.recovery;
                        code.clear();
                        error = null;
                        message = null;
                      });
                    },
              child: const Text('العودة'),
            ),

          const SizedBox(height: 16),
          const Text(
            'حسابك محمي بواسطة Supabase.',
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

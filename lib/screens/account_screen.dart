
import 'package:flutter/material.dart';
import '../state/address_state.dart';
import '../state/customer_session_state.dart';
import 'addresses_screen.dart';
import 'otp_login_screen.dart';
import 'orders_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({
    super.key,
    required this.addresses,
    required this.session,
  });

  final AddressState addresses;
  final CustomerSessionState session;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: session,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'حسابي',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
                color: Color(0xFF10213D),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const CircleAvatar(
                      radius: 32,
                      backgroundColor: Color(0xFFECE3D2),
                      child: Icon(
                        Icons.person_outline,
                        size: 34,
                        color: Color(0xFF10213D),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      session.isAuthenticated
                          ? 'حساب BMP المسجل'
                          : 'مرحبًا بك في BMP',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      session.isAuthenticated
                          ? (session.email ?? '')
                          : 'سجّل ببريدك الإلكتروني للوصول إلى حسابك',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: session.isAuthenticated
                          ? OutlinedButton.icon(
                              onPressed: () async {
                                await session.signOut();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'تم تسجيل الخروج من هذا الجهاز.',
                                      ),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.logout),
                              label: const Text('تسجيل الخروج'),
                            )
                          : FilledButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        OtpLoginScreen(session: session),
                                  ),
                                );
                              },
                              child: const Text(
                                'تسجيل الدخول / إنشاء حساب',
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.location_on_outlined,
                  color: Color(0xFF9A793B),
                ),
                title: const Text('عناويني'),
                subtitle: const Text('إضافة وإدارة عناوين التوصيل'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AddressesScreen(state: addresses),
                    ),
                  );
                },
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.receipt_long_outlined,
                  color: Color(0xFF9A793B),
                ),
                title: const Text('طلباتي'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const OrdersScreen(),
                    ),
                  );
                },
              ),
            ),
            for (final item in [
              (Icons.stars_outlined, 'BMP Customer Club'),
              (Icons.support_agent_outlined, 'خدمة العملاء'),
              (Icons.policy_outlined, 'سياسة الخصوصية والشروط'),
            ])
              Card(
                child: ListTile(
                  leading: Icon(
                    item.$1,
                    color: const Color(0xFF9A793B),
                  ),
                  title: Text(item.$2),
                  trailing: const Icon(Icons.chevron_left),
                ),
              ),
          ],
        ),
      );
}

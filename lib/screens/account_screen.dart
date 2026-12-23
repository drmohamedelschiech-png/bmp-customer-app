import 'package:flutter/material.dart';
import '../services/branch_whatsapp.dart';
import '../state/address_state.dart';
import '../state/app_state.dart';
import '../state/cart_state.dart';
import '../state/customer_session_state.dart';
import 'addresses_screen.dart';
import 'club_screen.dart';
import 'orders_screen.dart';
import 'otp_login_screen.dart';
import 'privacy_policy_screen.dart';
import 'services_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({
    super.key,
    required this.addresses,
    required this.session,
    required this.app,
    required this.cart,
  });

  final AddressState addresses;
  final CustomerSessionState session;
  final AppState app;
  final CartState cart;

  Future<void> _contactBranch(BuildContext context) async {
    final opened = await bmpOpenWhatsApp(
      app.selectedBranch,
      'أهلاً BMP، عايز أستفسر عن خدمة العملاء من فرع '
      '${app.selectedBranch}',
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح واتساب على هذا الجهاز.')),
      );
    }
  }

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
                                try {
                                  await session.signOut();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'تم تسجيل الخروج من هذا الجهاز.',
                                      ),
                                    ),
                                  );
                                } catch (error) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'تعذر تسجيل الخروج: $error',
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
                      builder: (_) => OrdersScreen(cart: cart),
                    ),
                  );
                },
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.grid_view_rounded,
                  color: Color(0xFF9A793B),
                ),
                title: const Text('خدماتنا'),
                subtitle: const Text('توصيل، استشارات، تركيبات وأكثر'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ServicesScreen(app: app),
                  ),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.support_agent_outlined,
                  color: Color(0xFF9A793B),
                ),
                title: const Text('خدمة العملاء'),
                subtitle: Text('واتساب فرع ${app.selectedBranch}'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => _contactBranch(context),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.stars_outlined,
                  color: Color(0xFF9A793B),
                ),
                title: const Text('BMP Customer Club'),
                subtitle: const Text('طلب العضوية وكارت النادي'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ClubScreen(app: app),
                  ),
                ),
              ),
            ),
            Card(
              child: Column(
                children: [
                  const ListTile(
                    leading: Icon(
                      Icons.location_on_outlined,
                      color: Color(0xFF9A793B),
                    ),
                    title: Text('عناويني'),
                    subtitle: Text('العناوين المحفوظة للتوصيل'),
                  ),
                  for (final saved in addresses.addresses)
                    ListTile(
                      dense: true,
                      title: Text(saved.label),
                      subtitle: Text(saved.fullAddress),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final removed =
                              await addresses.removeAndPersist(saved.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                removed
                                    ? 'اتمسح العنوان.'
                                    : 'اتمسح من الجهاز، والخادم رفض الحذف، '
                                        'فهيرجع تاني بعد التحديث.',
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  if (addresses.addresses.isEmpty)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Text(
                        'مفيش عناوين محفوظة لسه.',
                        style: TextStyle(color: Colors.black54),
                      ),
                    ),
                ],
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.policy_outlined,
                  color: Color(0xFF9A793B),
                ),
                title: const Text('سياسة الخصوصية والشروط'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PrivacyPolicyScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
}

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/customer_orders_service.dart';
import '../state/address_state.dart';
import '../state/app_state.dart';
import '../state/customer_session_state.dart';
import 'addresses_screen.dart';
import 'orders_screen.dart';
import 'otp_login_screen.dart';
import 'privacy_policy_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({
    super.key,
    required this.addresses,
    required this.session,
    required this.app,
  });

  final AddressState addresses;
  final CustomerSessionState session;
  final AppState app;

  static const branchWhatsApp = {
    'خسرو': '201055595481',
    'حيدر': '201550080997',
  };

  Future<void> _contactBranch(BuildContext context) async {
    final number =
        branchWhatsApp[app.selectedBranch] ?? branchWhatsApp['خسرو']!;
    final opened = await launchUrl(
      Uri.parse('https://wa.me/$number'),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح واتساب على هذا الجهاز.')),
      );
    }
  }

  Future<void> _showClubSheet(BuildContext context) async {
    int completedCount = 0;
    double totalSpent = 0;
    if (session.isAuthenticated) {
      try {
        final orders = await CustomerOrdersService().list();
        for (final order in orders) {
          final status = '${order['status'] ?? ''}'.toLowerCase();
          if (status == 'completed') {
            completedCount++;
            final rawTotal = order['total'];
            totalSpent += rawTotal is num
                ? rawTotal.toDouble()
                : double.tryParse('$rawTotal') ?? 0;
          }
        }
      } catch (_) {
        // Show club preview gracefully if unavailable.
      }
    }

    final points = (totalSpent / 10).floor();
    final tier = points >= 200
        ? 'ذهبي'
        : points >= 50
            ? 'فضي'
            : 'عضو جديد';

    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.stars_rounded,
                size: 52,
                color: Color(0xFFC6A15B),
              ),
              const SizedBox(height: 10),
              const Text(
                'BMP Customer Club',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF10213D),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                session.isAuthenticated
                    ? 'اكسب نقطة مقابل كل 10 ج.م من طلباتك المكتملة.'
                    : 'سجّل الدخول للاطلاع على نقاطك ومزايا العضوية.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54, height: 1.6),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _clubStat('النقاط التقديرية', '$points'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _clubStat('الطلبات المكتملة', '$completedCount'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _clubStat('الفئة', tier),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('حسنًا'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _clubStat(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F0E6),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: Color(0xFF10213D),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
      );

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
                subtitle: const Text('نقاط الولاء ومستوى العضوية'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => _showClubSheet(context),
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

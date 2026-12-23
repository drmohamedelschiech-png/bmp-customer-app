import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/app_state.dart';

/// One service the BMP branches actually offer.
///
/// Copy rules: no prices, no discount percentages, no medicine brand names
/// and no medical claims. The monthly-medicine discount is explained on
/// WhatsApp, never here.
class PharmacyService {
  const PharmacyService({
    required this.name,
    required this.line,
    required this.shortcut,
    required this.icon,
  });

  final String name;
  final String line;
  final String shortcut;
  final IconData icon;
}

const List<PharmacyService> bmpServices = [
  PharmacyService(
    name: 'توصيل منزلي',
    line: 'بنوصّلك طلبك لحد باب البيت في حلوان و١٥ مايو '
        'وحدائق حلوان والتبين وكفر العلو.',
    shortcut: 'توصيل منزلي',
    icon: Icons.delivery_dining_outlined,
  ),
  PharmacyService(
    name: 'خصم الأدوية الشهرية',
    line: 'لو بتاخد أدويتك كل شهر بانتظام، ابعتلنا على واتساب الفرع '
        'ونقولك الخصم المتاح ليك.',
    shortcut: 'خصم شهري',
    icon: Icons.event_repeat_outlined,
  ),
  PharmacyService(
    name: 'استشارات طبية',
    line: 'الصيدلي بيراجع معاك الروشتة والأدوية اللي بتاخدها '
        'ويجاوبك على أي سؤال.',
    shortcut: 'استشارات',
    icon: Icons.medical_services_outlined,
  ),
  PharmacyService(
    name: 'كورسات تغذية علاجية',
    line: 'كورس تغذية علاجية بمتابعة مستمرة، بنمشي معاك خطوة بخطوة '
        'لحد ما توصل لهدفك.',
    shortcut: 'تغذية علاجية',
    icon: Icons.restaurant_menu_outlined,
  ),
  PharmacyService(
    name: 'مستحضرات تجميل واستشارات جلدية',
    line: 'مستحضرات تجميل ومنتجات عناية، ومعاها استشارة تساعدك '
        'تختار اللي يناسب بشرتك.',
    shortcut: 'تجميل وجلدية',
    icon: Icons.face_retouching_natural_outlined,
  ),
  PharmacyService(
    name: 'تركيبات طبية',
    line: 'بنحضّر التركيبات الطبية اللي الروشتة بتطلبها، وتستلمها '
        'من الفرع أو مع التوصيل.',
    shortcut: 'تركيبات',
    icon: Icons.science_outlined,
  ),
];

/// WhatsApp numbers of the two branches, as used on the customer service card.
const Map<String, String> bmpBranchWhatsApp = {
  'خسرو': '201055595481',
  'حيدر': '201550080997',
};

Uri bmpServiceWhatsAppUri(String branch, String serviceName) {
  final number = bmpBranchWhatsApp[branch] ?? bmpBranchWhatsApp['خسرو']!;
  final text = 'أهلاً BMP، عايز أطلب خدمة $serviceName من فرع $branch';
  return Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(text)}');
}

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key, required this.app});

  final AppState app;

  Future<void> _openWhatsApp(
    BuildContext context,
    PharmacyService service,
  ) async {
    final opened = await launchUrl(
      bmpServiceWhatsAppUri(app.selectedBranch, service.name),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح واتساب على هذا الجهاز.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('خدماتنا'),
          backgroundColor: const Color(0xFF10213D),
          foregroundColor: Colors.white,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            const Text(
              'خدمات صيدليات BMP',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF10213D),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'اختار الخدمة اللي محتاجها وابعتلنا على واتساب فرع '
              '${app.selectedBranch}.',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 236,
              ),
              itemCount: bmpServices.length,
              itemBuilder: (context, i) =>
                  _serviceCard(context, bmpServices[i]),
            ),
            const SizedBox(height: 18),
            const Text(
              'الخدمات متاحة من الفرعين، والتفاصيل على واتساب الفرع.',
              style: TextStyle(fontSize: 11, color: Colors.black45),
            ),
          ],
        ),
      ),
    );
  }

  Widget _serviceCard(BuildContext context, PharmacyService service) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAE3D7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFF5EFE2),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(service.icon, color: const Color(0xFF9A793B), size: 21),
          ),
          const SizedBox(height: 9),
          Text(
            service.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF10213D),
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Text(
              service.line,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: Colors.black54,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 34,
            child: FilledButton(
              onPressed: () => _openWhatsApp(context, service),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF10213D),
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'اطلب على واتساب',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

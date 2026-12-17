import 'package:flutter/material.dart';
import '../models/product.dart';
import '../state/app_state.dart';
import '../state/cart_state.dart';
import '../widgets/product_card.dart';
import '../widgets/section_title.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.cart, required this.app, required this.onShop});
  final CartState cart;
  final AppState app;
  final VoidCallback onShop;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: app,
    builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 24), children: [
      Row(children: [
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('BMP PHARMACIES', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF10213D), letterSpacing: .5)),
          Text('عائلتك الثانية', style: TextStyle(color: Color(0xFF9A793B), fontSize: 12)),
        ])),
        IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none, color: Color(0xFF10213D))),
      ]),
      const SizedBox(height: 14),
      InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _chooseBranch(context, app),
        child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFFEAE3D7))),
          child: Row(children: [const Icon(Icons.location_on_outlined, color: Color(0xFFC6A15B)), const SizedBox(width: 8), Expanded(child: Text('الفرع المختار: ${app.selectedBranch}', style: const TextStyle(fontWeight: FontWeight.w700))), const Icon(Icons.keyboard_arrow_down)])),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(20), height: 165,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF10213D), Color(0xFF263F64)])),
        child: Stack(children: [
          Positioned(left: -4, bottom: -20, child: Icon(Icons.health_and_safety_outlined, size: 130, color: Colors.white.withValues(alpha: .08))),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('رعايتك الصحية أقرب', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('اطلب احتياجاتك واستلمها بالطريقة المناسبة لك', style: TextStyle(color: Colors.white70, fontSize: 12)),
            const Spacer(),
            FilledButton(onPressed: onShop, style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC6A15B), foregroundColor: const Color(0xFF10213D)), child: const Text('تسوق الآن')),
          ]),
        ]),
      ),
      const SizedBox(height: 22),
      const SectionTitle('تسوق حسب القسم'),
      const SizedBox(height: 12),
      Row(children: [
        _category(context, Icons.medication_outlined, 'الأدوية', onShop),
        _category(context, Icons.spa_outlined, 'العناية', onShop),
        _category(context, Icons.health_and_safety_outlined, 'الفيتامينات', onShop),
        _category(context, Icons.face_retouching_natural, 'التجميل', onShop),
      ]),
      const SizedBox(height: 22),
      const SectionTitle('منتجات مختارة', action: 'الأكثر طلبًا'),
      const SizedBox(height: 10),
      SizedBox(height: 235, child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) => SizedBox(width: 166, child: ProductCard(product: demoProducts[i], onAdd: () { cart.add(demoProducts[i]); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت الإضافة إلى السلة'))); })),
      )),
      const SizedBox(height: 18),
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFFECE3D2), borderRadius: BorderRadius.circular(16)), child: const Row(children: [Icon(Icons.stars_rounded, color: Color(0xFF9A793B), size: 30), SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('BMP Customer Club', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF10213D))), Text('مزايا وامتيازات تناسب مشترياتك', style: TextStyle(fontSize: 12, color: Colors.black54))]))])),
    ]),
  );

  Widget _category(BuildContext context, IconData icon, String label, VoidCallback tap) => Expanded(child: InkWell(onTap: tap, child: Column(children: [
    Container(height: 56, width: 56, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFEAE3D7))), child: Icon(icon, color: const Color(0xFF9A793B))),
    const SizedBox(height: 7), Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
  ])));

  void _chooseBranch(BuildContext context, AppState app) {
    showModalBottomSheet(context: context, builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Padding(padding: EdgeInsets.all(18), child: Text('اختر الفرع', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
      for (final branch in ['خسرو', 'حيدر']) ListTile(title: Text('فرع $branch'), trailing: app.selectedBranch == branch ? const Icon(Icons.check, color: Color(0xFFC6A15B)) : null, onTap: () { app.setBranch(branch); Navigator.pop(context); }),
    ])));
  }
}

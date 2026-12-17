import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../models/product.dart';
import '../services/api_client.dart';
import '../services/catalog_service.dart';
import '../state/cart_state.dart';
import '../widgets/product_card.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.cart});
  final CartState cart;
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  String category = 'الكل';
  String query = '';
  List<Product> allProducts = demoProducts;
  bool loading = false;
  String? sourceNote;
  final categories = ['الكل', 'أدوية', 'فيتامينات', 'العناية بالبشرة'];

  @override
  void initState() {
    super.initState();
    _loadRemoteProducts();
  }

  Future<void> _loadRemoteProducts() async {
    if (!ApiConfig.isConfigured) {
      sourceNote = 'عرض بيانات تجريبية — لم يتم ضبط الخادم';
      return;
    }
    setState(() => loading = true);
    try {
      final remote = await CatalogService(ApiClient()).getProducts(limit: 60);
      if (!mounted) return;
      setState(() {
        allProducts = remote;
        sourceNote = 'المنتجات محمّلة من خادم BMP';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => sourceNote = 'تعذر تحميل الكتالوج (${e.statusCode ?? 'اتصال'}). يتم عرض بيانات تجريبية.');
    } catch (_) {
      if (!mounted) return;
      setState(() => sourceNote = 'تعذر الاتصال بالخادم. يتم عرض بيانات تجريبية.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = allProducts.where((p) =>
      (category == 'الكل' || p.category == category) &&
      p.name.toLowerCase().contains(query.toLowerCase())).toList();

    return Column(children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 8),
        child: Align(alignment: Alignment.centerRight, child: Text('المتجر',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: Color(0xFF10213D)))),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: TextField(
          decoration: const InputDecoration(hintText: 'ابحث عن دواء أو منتج...', prefixIcon: Icon(Icons.search)),
          onChanged: (v) => setState(() => query = v),
        ),
      ),
      if (sourceNote != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 7, 18, 0),
          child: Align(alignment: Alignment.centerRight, child: Text(sourceNote!, style: const TextStyle(fontSize: 10, color: Colors.black45))),
        ),
      if (loading) const LinearProgressIndicator(minHeight: 2),
      const SizedBox(height: 8),
      SizedBox(
        height: 42,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          children: categories.map((c) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(label: Text(c), selected: category == c, onSelected: (_) => setState(() => category = c)),
          )).toList(),
        ),
      ),
      Expanded(
        child: products.isEmpty
          ? const Center(child: Text('لا توجد منتجات مطابقة'))
          : GridView.builder(
              padding: const EdgeInsets.all(14),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .69,
              ),
              itemCount: products.length,
              itemBuilder: (_, i) => ProductCard(
                product: products[i],
                onAdd: () {
                  widget.cart.add(products[i]);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت الإضافة إلى السلة')));
                },
              ),
            ),
      ),
    ]);
  }
}


import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/product.dart';
import '../state/app_state.dart';
import '../state/cart_state.dart';
import '../widgets/product_card.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({
    super.key,
    required this.cart,
    required this.app,
  });

  final CartState cart;
  final AppState app;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  String category = 'الكل';
  String query = '';

  List<Product> allProducts = [];
  bool loading = false;
  String? sourceNote;

  final categories = [
    'الكل',
    'أدوية',
    'فيتامينات',
    'العناية بالبشرة',
    'منتجات',
  ];

  String get branchId {
    return widget.app.selectedBranch == 'حيدر'
        ? 'a69061cf-d605-4a61-8889-2fdd06e1587e'
        : 'a81d9398-b82c-46b4-ba48-feebc0865e16';
  }

  @override
  void initState() {
    super.initState();
    widget.app.addListener(_onBranchChanged);
    _loadRemoteProducts();
  }

  @override
  void dispose() {
    widget.app.removeListener(_onBranchChanged);
    super.dispose();
  }

  void _onBranchChanged() {
    _loadRemoteProducts();
  }

  Future<void> _loadRemoteProducts() async {
    setState(() {
      loading = true;
      sourceNote = 'جاري تحميل منتجات ${widget.app.selectedBranch}...';
    });

    try {
      final response = await Supabase.instance.client
          .from('products')
          .select(
            'id,name,category,description,selling_price,'
            'inventory!inner(quantity,reserved_quantity,branch_id)',
          )
          .eq('is_active', true)
          .eq('inventory.branch_id', branchId);

      final loadedProducts = <Product>[];

      for (final row in response) {
        final inventoryRows = row['inventory'] as List? ?? [];

        double availableQuantity = 0;

        for (final inventory in inventoryRows) {
          final quantity = inventory['quantity'] is num
              ? (inventory['quantity'] as num).toDouble()
              : double.tryParse('${inventory['quantity']}') ?? 0;

          final reserved = inventory['reserved_quantity'] is num
              ? (inventory['reserved_quantity'] as num).toDouble()
              : 0;

          availableQuantity += quantity - reserved;
        }

        if (availableQuantity > 0) {
          loadedProducts.add(Product.fromJson(row));
        }
      }

      if (!mounted) return;

      setState(() {
        allProducts = loadedProducts;
        sourceNote =
            '${allProducts.length} منتج متاح في فرع ${widget.app.selectedBranch}';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        allProducts = [];
        sourceNote = 'تعذر تحميل المنتجات من الخادم. حاول مرة أخرى.';
      });
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = allProducts.where((p) {
      final matchesCategory =
          category == 'الكل' || p.category == category;

      final matchesQuery =
          p.name.toLowerCase().contains(query.toLowerCase());

      return matchesCategory && matchesQuery;
    }).toList();

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, 8),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              'المتجر',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
                color: Color(0xFF10213D),
              ),
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'ابحث عن دواء أو منتج...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => query = v),
          ),
        ),

        if (sourceNote != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 7, 18, 0),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                sourceNote!,
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.black45,
                ),
              ),
            ),
          ),

        if (loading)
          const LinearProgressIndicator(minHeight: 2),

        const SizedBox(height: 8),

        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            children: categories.map((c) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(c),
                  selected: category == c,
                  onSelected: (_) => setState(() => category = c),
                ),
              );
            }).toList(),
          ),
        ),

        Expanded(
          child: loading && allProducts.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : products.isEmpty
                  ? const Center(
                      child: Text('لا توجد منتجات متاحة في هذا الفرع'),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(14),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: .69,
                      ),
                      itemCount: products.length,
                      itemBuilder: (_, i) => ProductCard(
                        product: products[i],
                        onAdd: () {
                          widget.cart.add(products[i]);

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تمت الإضافة إلى السلة'),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}

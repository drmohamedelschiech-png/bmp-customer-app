import 'dart:async';

import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/store_repository.dart';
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
  final storeRepo = StoreRepository();

  String query = '';
  Timer? _debounce;
  List<Product>? searchResults;
  bool searching = false;
  String _lastBranch = '';
  List<Product> allProducts = [];
  bool loading = false;
  String? sourceNote;
  String? searchNote;

  static const _defaultCategories = [
    'الكل',
    'أدوية',
    'فيتامينات',
    'العناية بالبشرة',
    'منتجات',
  ];

  @override
  void initState() {
    super.initState();
    _lastBranch = widget.app.selectedBranch;
    widget.app.addListener(_onAppStateChanged);
    _loadRemoteProducts();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.app.removeListener(_onAppStateChanged);
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() => query = value);
    _debounce?.cancel();

    final term = value.trim();
    if (term.isEmpty) {
      setState(() {
        searchResults = null;
        searchNote = null;
        searching = false;
      });
      return;
    }

    setState(() => searching = true);
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      try {
        final found = await storeRepo.searchBranchProducts(
          widget.app.selectedBranch,
          term,
        );
        if (!mounted) return;
        setState(() {
          searchResults = found;
          searchNote = found.isEmpty
              ? 'مفيش نتايج للبحث ده في فرع '
                  '${widget.app.selectedBranch}.'
              : null;
          searching = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          searchResults = const <Product>[];
          searchNote = 'تعذر البحث في المتجر. اسحب للتحديث وحاول تاني.';
          searching = false;
        });
      }
    });
  }

  void _onAppStateChanged() {
    if (widget.app.selectedBranch != _lastBranch) {
      _lastBranch = widget.app.selectedBranch;
      _loadRemoteProducts();
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadRemoteProducts() async {
    final branch = widget.app.selectedBranch;
    setState(() {
      loading = true;
      sourceNote = 'جاري تحميل منتجات $branch...';
    });

    try {
      final loadedProducts = await storeRepo.loadBranchProducts(branch);
      if (!mounted) return;
      setState(() {
        allProducts = loadedProducts;
        sourceNote = '${allProducts.length} منتج متاح في فرع $branch';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        allProducts = [];
        sourceNote = 'تعذر تحميل المنتجات من الخادم. اسحب للتحديث.';
      });
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  List<String> get _categories {
    final set = <String>{..._defaultCategories};
    for (final p in allProducts) {
      if (p.category.trim().isNotEmpty) {
        set.add(p.category.trim());
      }
    }
    return set.toList();
  }

  void _showProductDetails(Product product) {
    int qty = 1;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F0E8),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.medication_outlined,
                        size: 34,
                        color: Color(0xFFC6A15B),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF10213D),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            product.category,
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (product.description.trim().isNotEmpty) ...[
                  Text(
                    product.description,
                    style: const TextStyle(height: 1.6, color: Colors.black87),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Text(
                      '${product.price.toStringAsFixed(2)} ج.م',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF10213D),
                      ),
                    ),
                    const Spacer(),
                    if (product.availableQuantity != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF5EE),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'متوفر',
                          style: TextStyle(
                            color: Color(0xFF28764A),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                if (product.requiresPrescription) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF5E6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Color(0xFFC18A2D),
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'هذا المنتج يتطلب وصفة طبية ومراجعة صيدلي قبل الصرف.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (product.availableQuantity != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'الحد الأقصى للطلب: ${product.availableQuantity!.toStringAsFixed(0)} قطع',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    IconButton.outlined(
                      onPressed: qty > 1
                          ? () => setModalState(() => qty--)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '$qty',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton.outlined(
                      onPressed: () {
                        final max = product.availableQuantity;
                        if (max == null || qty < max) {
                          setModalState(() => qty++);
                        }
                      },
                      icon: const Icon(Icons.add),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          for (var i = 0; i < qty; i++) {
                            widget.cart.add(product);
                          }
                          Navigator.pop(sheetContext);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'تمت إضافة $qty × ${product.name} إلى السلة',
                              ),
                            ),
                          );
                        },
                        child: Text(
                          'إضافة (${(product.price * qty).toStringAsFixed(0)} ج.م)',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCategory = widget.app.selectedCategory;
    final serverResults = searchResults;
    final source = serverResults ?? allProducts;
    final products = source.where((p) {
      final matchesCategory =
          activeCategory == 'الكل' || p.category == activeCategory;
      return matchesCategory;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'المتجر',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF10213D),
                  ),
                ),
              ),
              Chip(
                avatar: const Icon(
                  Icons.storefront_outlined,
                  size: 16,
                  color: Color(0xFF9A793B),
                ),
                label: Text('فرع ${widget.app.selectedBranch}'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'ابحث عن دواء أو منتج...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: _onSearchChanged,
          ),
        ),
        if (sourceNote != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 7, 18, 0),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                sourceNote!,
                style: const TextStyle(fontSize: 10, color: Colors.black45),
              ),
            ),
          ),
        if (searchNote != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 7, 18, 0),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                searchNote!,
                style: const TextStyle(fontSize: 11, color: Color(0xFF9E3B3B)),
              ),
            ),
          ),
        if (loading) const LinearProgressIndicator(minHeight: 2),
        const SizedBox(height: 8),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            children: _categories.map((c) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(c),
                  selected: activeCategory == c,
                  onSelected: (_) => widget.app.setCategory(c),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadRemoteProducts,
            child: loading && allProducts.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : products.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 120),
                          Center(
                            child: Text('لا توجد منتجات متاحة بهذا البحث'),
                          ),
                        ],
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(14),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: .66,
                        ),
                        itemCount: products.length,
                        itemBuilder: (_, i) => ProductCard(
                          product: products[i],
                          onTap: () => _showProductDetails(products[i]),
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
        ),
      ],
    );
  }
}

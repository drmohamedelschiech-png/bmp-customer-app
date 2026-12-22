import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/store_repository.dart';
import '../state/app_state.dart';
import '../state/cart_state.dart';
import '../widgets/notifications_bell.dart';
import '../widgets/product_card.dart';
import '../widgets/section_title.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.cart,
    required this.app,
    required this.onShop,
    this.onOpenPrescription,
  });

  final CartState cart;
  final AppState app;
  final VoidCallback onShop;
  final VoidCallback? onOpenPrescription;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final storeRepo = StoreRepository();
  List<Product> featured = const [];
  bool loadingProducts = false;
  bool usingFallback = false;

  @override
  void initState() {
    super.initState();
    widget.app.addListener(_onBranchChanged);
    _loadFeatured();
  }

  @override
  void dispose() {
    widget.app.removeListener(_onBranchChanged);
    super.dispose();
  }

  String? _lastBranch;

  void _onBranchChanged() {
    if (_lastBranch != widget.app.selectedBranch) {
      _loadFeatured();
    }
  }

  Future<void> _loadFeatured() async {
    final branch = widget.app.selectedBranch;
    _lastBranch = branch;
    setState(() => loadingProducts = true);
    try {
      final live = await storeRepo.loadBranchProducts(branch);
      if (!mounted) return;
      if (live.isNotEmpty) {
        setState(() {
          featured = live.take(8).toList();
          usingFallback = false;
        });
      } else {
        setState(() {
          featured = demoProducts.take(4).toList();
          usingFallback = true;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        featured = demoProducts.take(4).toList();
        usingFallback = true;
      });
    } finally {
      if (mounted) {
        setState(() => loadingProducts = false);
      }
    }
  }

  void _goToCategory(String category) {
    widget.app.setCategory(category);
    widget.onShop();
  }

  @override
  Widget build(BuildContext context) {
    final displayProducts =
        featured.isEmpty ? demoProducts.take(4).toList() : featured;

    return AnimatedBuilder(
      animation: widget.app,
      builder: (context, _) => RefreshIndicator(
        onRefresh: _loadFeatured,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            const Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BMP PHARMACIES',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF10213D),
                          letterSpacing: .5,
                        ),
                      ),
                      Text(
                        'عائلتك الثانية',
                        style: TextStyle(
                          color: Color(0xFF9A793B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                NotificationsBell(),
              ],
            ),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () => _chooseBranch(context, widget.app),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFFEAE3D7)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: Color(0xFFC6A15B),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الفرع المختار: ${widget.app.selectedBranch}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              height: 168,
              decoration: BoxDecoration(
import '../models/product.dart';
import '../services/store_repository.dart';
import '../state/app_state.dart';
import '../state/cart_state.dart';
import '../widgets/notifications_bell.dart';
import '../widgets/product_card.dart';
import '../widgets/section_title.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.cart,
    required this.app,
    required this.onShop,
    this.onOpenPrescription,
  });

  final CartState cart;
  final AppState app;
  final VoidCallback onShop;
  final VoidCallback? onOpenPrescription;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final storeRepo = StoreRepository();
  List<Product> featured = const [];
  bool loadingProducts = false;
  bool usingFallback = false;

  @override
  void initState() {
    super.initState();
    widget.app.addListener(_onBranchChanged);
    _loadFeatured();
  }

  @override
  void dispose() {
    widget.app.removeListener(_onBranchChanged);
    super.dispose();
  }

  String? _lastBranch;

  void _onBranchChanged() {
    if (_lastBranch != widget.app.selectedBranch) {
      _loadFeatured();
    }
  }

  Future<void> _loadFeatured() async {
    final branch = widget.app.selectedBranch;
    _lastBranch = branch;
    setState(() => loadingProducts = true);
    try {
      final live = await storeRepo.loadBranchProducts(branch);
      if (!mounted) return;
      if (live.isNotEmpty) {
        setState(() {
          featured = live.take(8).toList();
          usingFallback = false;
        });
      } else {
        setState(() {
          featured = demoProducts.take(4).toList();
          usingFallback = true;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        featured = demoProducts.take(4).toList();
        usingFallback = true;
      });
    } finally {
      if (mounted) {
        setState(() => loadingProducts = false);
      }
    }
  }

  bool _isPreview(Product product) =>
      demoProducts.any((demo) => demo.id == product.id);

  void _goToCategory(String category) {
    widget.app.setCategory(category);
    widget.onShop();
  }

  @override
  Widget build(BuildContext context) {
    final displayProducts =
        featured.isEmpty ? demoProducts.take(4).toList() : featured;

    return AnimatedBuilder(
      animation: widget.app,
      builder: (context, _) => RefreshIndicator(
        onRefresh: _loadFeatured,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            const Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BMP PHARMACIES',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF10213D),
                          letterSpacing: .5,
                        ),
                      ),
                      Text(
                        'عائلتك الثانية',
                        style: TextStyle(
                          color: Color(0xFF9A793B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                NotificationsBell(),
              ],
            ),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () => _chooseBranch(context, widget.app),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFFEAE3D7)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: Color(0xFFC6A15B),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الفرع المختار: ${widget.app.selectedBranch}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              height: 168,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFF10213D), Color(0xFF263F64)],
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: -4,
                    bottom: -20,
                    child: Icon(
                      Icons.health_and_safety_outlined,
                      size: 130,
                      color: Colors.white.withValues(alpha: .08),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'رعايتك الصحية أقرب',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'اطلب احتياجاتك واستلمها بالطريقة المناسبة لك',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          FilledButton(
                            onPressed: () {
                              widget.app.setCategory('الكل');
                              widget.onShop();
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFC6A15B),
                              foregroundColor: const Color(0xFF10213D),
                            ),
                            child: const Text('تسوق الآن'),
                          ),
                          if (widget.onOpenPrescription != null) ...[
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: widget.onOpenPrescription,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white54),
                              ),
                              child: const Text('ارفع روشتة'),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionTitle('تسوق حسب القسم'),
            const SizedBox(height: 12),
            Row(
              children: [
                _category(
                  context,
                  Icons.medication_outlined,
                  'الأدوية',
                  () => _goToCategory('أدوية'),
                ),
                _category(
                  context,
                  Icons.spa_outlined,
                  'العناية',
                  () => _goToCategory('العناية بالبشرة'),
                ),
                _category(
                  context,
                  Icons.health_and_safety_outlined,
                  'الفيتامينات',
                  () => _goToCategory('فيتامينات'),
                ),
                _category(
                  context,
                  Icons.grid_view_rounded,
                  'الكل',
                  () => _goToCategory('الكل'),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SectionTitle(
              'منتجات متاحة في ${widget.app.selectedBranch}',
              action: usingFallback ? 'معاينة فقط' : 'مباشر',
            ),
            if (loadingProducts)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (usingFallback && !loadingProducts)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'المنتجات دي للعرض فقط ومش متاحة للطلب. اسحب لأسفل للتحديث.',
                  style: TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ),
            const SizedBox(height: 10),
            SizedBox(
              height: 248,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: displayProducts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final product = displayProducts[i];
                  final preview = _isPreview(product);
                  return SizedBox(
                    width: 168,
                    child: ProductCard(
                      product: product,
                      onAdd: () {
                        if (preview) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'المنتج ده معاينة بس ومش متاح للطلب. افتح المتجر واطلب من المنتجات المتاحة.',
                              ),
                            ),
                          );
                          return;
                        }
                        widget.cart.add(product);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تمت الإضافة إلى السلة'),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFECE3D2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.stars_rounded,
                    color: Color(0xFF9A793B),
                    size: 30,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BMP Customer Club',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF10213D),
                          ),
                        ),
                        Text(
                          'مزايا وامتيازات تناسب مشترياتك',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _category(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback tap,
  ) =>
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: tap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                Container(
                  height: 56,
                  width: 56,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFEAE3D7)),
                  ),
                  child: Icon(icon, color: const Color(0xFF9A793B)),
                ),
                const SizedBox(height: 7),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  void _chooseBranch(BuildContext context, AppState app) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'اختر الفرع',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            for (final branch in ['خسرو', 'حيدر'])
              ListTile(
                title: Text('فرع $branch'),
                trailing: app.selectedBranch == branch
                    ? const Icon(Icons.check, color: Color(0xFFC6A15B))
                    : null,
                onTap: () {
                  app.setBranch(branch);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }
}

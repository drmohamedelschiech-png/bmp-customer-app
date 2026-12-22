class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    this.oldPrice,
    this.description = '',
    this.requiresPrescription = false,
    this.availableQuantity,
  });

  final String id;
  final String name;
  final String category;
  final double price;
  final double? oldPrice;
  final String description;
  final bool requiresPrescription;
  final double? availableQuantity;

  bool get inStock => availableQuantity == null || availableQuantity! > 0;

  factory Product.fromJson(Map<String, dynamic> json, {double? availableQuantity}) {
    final rawPrice = json['selling_price'] ?? json['price'];
    final rawOldPrice = json['old_price'] ?? json['oldPrice'];

    return Product(
      id: '${json['id'] ?? ''}',
      name: (json['name'] ?? json['nameAr'] ?? json['nameEn'] ?? 'منتج بدون اسم').toString(),
      category: (json['category'] ?? json['categoryNameAr'] ?? 'منتجات')?.toString() ?? 'منتجات',
      price: rawPrice == null
          ? 0
          : (rawPrice is num
              ? rawPrice.toDouble()
              : double.tryParse(rawPrice.toString()) ?? 0),
      oldPrice: rawOldPrice == null
          ? null
          : (rawOldPrice is num
              ? rawOldPrice.toDouble()
              : double.tryParse(rawOldPrice.toString())),
      description: (json['description'] ?? '').toString(),
      requiresPrescription:
          json['requiresPrescription'] == true || json['requires_prescription'] == true,
      availableQuantity: availableQuantity,
    );
  }
}

const demoProducts = <Product>[
  Product(
    id: 'p1',
    name: 'Panadol Advance',
    category: 'أدوية',
    price: 48,
    oldPrice: 55,
    description: 'مسكن للألم وخافض للحرارة.',
  ),
  Product(
    id: 'p2',
    name: 'Vitamin D3',
    category: 'فيتامينات',
    price: 125,
    description: 'مكمل غذائي.',
  ),
  Product(
    id: 'p3',
    name: 'CeraVe Moisturizing Cream',
    category: 'العناية بالبشرة',
    price: 420,
    description: 'كريم مرطب للبشرة الجافة.',
  ),
  Product(
    id: 'p4',
    name: 'Omega 3',
    category: 'فيتامينات',
    price: 235,
    description: 'مكمل غذائي.',
  ),
  Product(
    id: 'p5',
    name: 'La Roche-Posay Cleanser',
    category: 'العناية بالبشرة',
    price: 560,
    description: 'غسول للوجه.',
  ),
  Product(
    id: 'p6',
    name: 'Augmentin 1g',
    category: 'أدوية',
    price: 95,
    description: 'يصرف وفق ضوابط الوصفة الطبية.',
    requiresPrescription: true,
  ),
];

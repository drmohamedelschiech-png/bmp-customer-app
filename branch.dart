class Branch {
  const Branch({required this.id, required this.code, required this.name, this.address = '', this.phone = ''});
  final String id, code, name, address, phone;

  factory Branch.fromJson(Map<String, dynamic> json) => Branch(
    id: (json['id'] ?? '').toString(),
    code: (json['code'] ?? '').toString(),
    name: (json['nameAr'] ?? json['nameEn'] ?? 'فرع BMP').toString(),
    address: (json['address'] ?? '').toString(),
    phone: (json['phone'] ?? '').toString(),
  );
}

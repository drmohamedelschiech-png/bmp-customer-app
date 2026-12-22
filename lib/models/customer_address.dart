class CustomerAddress {
  const CustomerAddress({
    required this.id,
    required this.label,
    required this.recipient,
    required this.phone,
    required this.area,
    required this.street,
    this.building = '',
    this.floor = '',
    this.apartment = '',
    this.notes = '',
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String recipient;
  final String phone;
  final String area;
  final String street;
  final String building;
  final String floor;
  final String apartment;
  final String notes;
  final bool isDefault;

  String get fullAddress => [
        area,
        street,
        if (building.isNotEmpty) 'عمارة $building',
        if (floor.isNotEmpty) 'الدور $floor',
        if (apartment.isNotEmpty) 'شقة $apartment',
      ].join('، ');

  factory CustomerAddress.fromJson(Map<String, dynamic> json) => CustomerAddress(
        id: '${json['id'] ?? ''}',
        label: '${json['label'] ?? 'المنزل'}',
        recipient: '${json['recipient'] ?? ''}',
        phone: '${json['phone'] ?? ''}',
        area: '${json['area'] ?? ''}',
        street: '${json['street'] ?? ''}',
        building: '${json['building'] ?? ''}',
        floor: '${json['floor'] ?? ''}',
        apartment: '${json['apartment'] ?? ''}',
        notes: '${json['notes'] ?? ''}',
        isDefault: json['is_default'] == true,
      );

  Map<String, dynamic> toInsertJson(String userId) => {
        'user_id': userId,
        'label': label,
        'recipient': recipient,
        'phone': phone,
        'area': area,
        'street': street,
        'building': building,
        'floor': floor,
        'apartment': apartment,
        'notes': notes,
        'is_default': isDefault,
      };
}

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
  });
  final String id, label, recipient, phone, area, street, building, floor, apartment, notes;

  String get fullAddress => [
    area, street,
    if (building.isNotEmpty) 'عمارة $building',
    if (floor.isNotEmpty) 'الدور $floor',
    if (apartment.isNotEmpty) 'شقة $apartment',
  ].join('، ');
}

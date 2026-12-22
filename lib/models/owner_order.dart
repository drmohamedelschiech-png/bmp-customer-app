class OwnerOrder {
  const OwnerOrder({
    required this.id,
    required this.orderNumber,
    required this.createdAt,
    required this.status,
    required this.total,
    this.customerName = '',
    this.customerPhone = '',
    this.fulfillment = '',
    this.paymentMethod = '',
  });

  final String id;
  final String orderNumber;
  final String createdAt;
  final String status;
  final double total;
  final String customerName;
  final String customerPhone;
  final String fulfillment;
  final String paymentMethod;

  factory OwnerOrder.fromJson(Map<String, dynamic> json) {
    return OwnerOrder(
      id: '${json['id'] ?? ''}',
      orderNumber: '${json['order_number'] ?? ''}',
      createdAt: '${json['created_at'] ?? ''}',
      status: '${json['status'] ?? ''}',
      total: _toDouble(json['total']),
      customerName: '${json['customer_name'] ?? ''}',
      customerPhone: '${json['customer_phone'] ?? ''}',
      fulfillment: '${json['fulfillment'] ?? ''}',
      paymentMethod: '${json['payment_method'] ?? ''}',
    );
  }
}

double _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse('${value ?? ''}') ?? 0;
}

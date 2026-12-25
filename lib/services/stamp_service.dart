import 'package:supabase_flutter/supabase_flutter.dart';

/// Stamps that fill one loyalty card.
const int stampsPerCard = 10;

int stampToInt(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse('${value ?? ''}') ?? 0;
}

class StampCustomer {
  const StampCustomer({
    required this.userId,
    required this.fullName,
    required this.phone,
    required this.tier,
    required this.cardNumber,
    required this.stamps,
  });

  final String userId;
  final String fullName;
  final String phone;
  final String tier;
  final String cardNumber;
  final int stamps;

  bool get hasCard => cardNumber.isNotEmpty;

  factory StampCustomer.fromJson(Map<String, dynamic> json) {
    return StampCustomer(
      userId: '${json['user_id'] ?? ''}',
      fullName: '${json['full_name'] ?? ''}',
      phone: '${json['phone'] ?? ''}',
      tier: '${json['tier'] ?? ''}',
      cardNumber: '${json['card_number'] ?? ''}',
      stamps: stampToInt(json['stamps']),
    );
  }
}

class StampService {
  StampService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<int> myCount() async {
    final result = await _client.rpc('stamp_my');
    if (result is Map) return stampToInt(result['count']);
    throw Exception('لم يرجع الخادم عدد الأختام.');
  }

  Future<List<StampCustomer>> searchCustomers(String query) async {
    final result = await _client.rpc(
      'owner_stamp_customers',
      params: {'p_query': query},
    );
    if (result is! List) return const <StampCustomer>[];
    return result
        .whereType<Map>()
        .map((row) => StampCustomer.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<int> add(String userId, String? branchId) async {
    final result = await _client.rpc(
      'stamp_add',
      params: {
        'p_user_id': userId,
        'p_branch_id': branchId,
      },
    );
    if (result is Map) return stampToInt(result['count']);
    throw Exception('لم يرجع الخادم عدد الأختام بعد الإضافة.');
  }

  Future<void> reset(String userId) async {
    await _client.rpc(
      'stamp_reset',
      params: {'p_user_id': userId},
    );
  }

  Future<String> issueCard({
    required String userId,
    required String tier,
    required String fullName,
    required String phone,
  }) async {
    final result = await _client.rpc(
      'owner_issue_card',
      params: {
        'p_user_id': userId,
        'p_tier': tier,
        'p_full_name': fullName,
        'p_phone': phone,
      },
    );
    if (result is Map) return '${result['card_number'] ?? ''}';
    throw Exception('لم يرجع الخادم نتيجة إصدار الكارت.');
  }

  /// The branch this customer actually orders from, most orders first.
  /// Empty when they have never ordered.
  Future<String> customerBranch(String userId) async {
    if (userId.isEmpty) return '';
    final result = await _client.rpc(
      'club_customer_branch',
      params: {'p_user_id': userId},
    );
    return result is String ? result : '';
  }
}

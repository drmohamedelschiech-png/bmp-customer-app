import 'package:supabase_flutter/supabase_flutter.dart';

const clubPendingStatus = 'قيد المراجعة';
const clubApprovedStatus = 'تمت الموافقة';
const clubRejectedStatus = 'مرفوض';

const clubTiers = <String>['فضي', 'ذهبي', 'بلاتيني'];

/// What he set: the monthly spend that puts a customer in each tier.
const Map<String, int> clubTierMonthlyThresholds = <String, int>{
  'فضي': 1000,
  'ذهبي': 1500,
  'بلاتيني': 2000,
};

/// A starting tier worked out from the customer's last three months of orders.
class ClubSpendSuggestion {
  const ClubSpendSuggestion({
    required this.monthlyAverage,
    required this.tier,
    required this.orderCount,
  });

  final double monthlyAverage;
  final String tier;
  final int orderCount;
}

class ClubRequest {
  const ClubRequest({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.address,
    required this.householdSize,
    required this.monthlyMedicines,
    required this.status,
    required this.tier,
    required this.cardNumber,
    required this.createdAt,
    this.tierSetAt = '',
  });

  final String id;
  final String fullName;
  final String phone;
  final String address;
  final int householdSize;
  final String monthlyMedicines;
  final String status;
  final String tier;
  final String cardNumber;
  final String createdAt;

  /// When he set the tier. The tier holds for three months after that.
  final String tierSetAt;

  DateTime? get tierLockedUntil {
    final set = DateTime.tryParse(tierSetAt);
    if (set == null) return null;
    return DateTime(set.year, set.month + 3, set.day);
  }

  bool get isTierLocked {
    final until = tierLockedUntil;
    return until != null && DateTime.now().isBefore(until);
  }

  bool get isPending => status == clubPendingStatus;
  bool get isApproved => status == clubApprovedStatus;
  bool get isRejected => status == clubRejectedStatus;

  factory ClubRequest.fromJson(Map<String, dynamic> json) {
    return ClubRequest(
      id: '${json['id'] ?? ''}',
      fullName: '${json['full_name'] ?? ''}',
      phone: '${json['phone'] ?? ''}',
      address: '${json['address'] ?? ''}',
      householdSize: _toInt(json['household_size']),
      monthlyMedicines: '${json['monthly_medicines'] ?? ''}',
      status: '${json['status'] ?? ''}',
      tier: '${json['tier'] ?? ''}',
      cardNumber: '${json['card_number'] ?? ''}',
      createdAt: '${json['created_at'] ?? ''}',
      tierSetAt: '${json['tier_set_at'] ?? ''}',
    );
  }
}

int _toInt(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse('${value ?? ''}') ?? 0;
}

class ClubService {
  ClubService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<ClubRequest?> myRequest() async {
    final result = await _client.rpc('club_my_request');

    if (result is Map) {
      return ClubRequest.fromJson(Map<String, dynamic>.from(result));
    }

    if (result is List && result.isNotEmpty) {
      final first = result.first;
      if (first is Map) {
        return ClubRequest.fromJson(Map<String, dynamic>.from(first));
      }
    }

    return null;
  }

  Future<void> submit({
    required String fullName,
    required String phone,
    required String address,
    required int householdSize,
    required String monthlyMedicines,
    required bool consent,
  }) async {
    await _client.rpc(
      'club_submit_request',
      params: {
        'p_full_name': fullName,
        'p_phone': phone,
        'p_address': address,
        'p_household_size': householdSize,
        'p_monthly_medicines': monthlyMedicines,
        'p_consent': consent,
      },
    );
  }

  Future<List<ClubRequest>> pendingRequests() async {
    final result = await _client.rpc('owner_membership_requests');
    if (result is! List) return const <ClubRequest>[];
    return result
        .whereType<Map>()
        .map((row) => ClubRequest.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<void> approve(String id, String tier) async {
    await _client.rpc(
      'owner_approve_membership',
      params: {'p_id': id, 'p_tier': tier},
    );
  }

  Future<void> reject(String id) async {
    await _client.rpc(
      'owner_reject_membership',
      params: {'p_id': id},
    );
  }

  /// The tier lock for one membership, read from the database.
  Future<Map<String, dynamic>> tierLock(String id) async {
    final result = await _client.rpc('owner_tier_lock', params: {'p_id': id});
    if (result is Map) return Map<String, dynamic>.from(result);
    return const <String, dynamic>{};
  }

  /// Moves a tier before its three months are up, because he said so.
  Future<void> forceTier(String id, String tier) async {
    await _client.rpc(
      'owner_force_tier',
      params: {'p_id': id, 'p_tier': tier},
    );
  }

  /// Averages what the customer spent over the last three months and picks
  /// the tier that fits. The owner still chooses the tier himself; this only
  /// fills the sheet with a starting value.
  Future<ClubSpendSuggestion?> suggestTier(String phone) async {
    final digits = _phoneDigits(phone);
    if (digits.isEmpty) return null;

    final result = await _client.rpc(
      'owner_recent_orders',
      params: {'p_branch_id': null, 'p_limit': 500},
    );
    if (result is! List) return null;

    final since = DateTime.now().subtract(const Duration(days: 90));
    var total = 0.0;
    var count = 0;
    for (final row in result.whereType<Map>()) {
      final order = Map<String, dynamic>.from(row);
      if (_phoneDigits('${order['customer_phone'] ?? ''}') != digits) continue;
      if ('${order['status'] ?? ''}' == 'cancelled') continue;
      final createdAt = DateTime.tryParse('${order['created_at'] ?? ''}');
      if (createdAt != null && createdAt.isBefore(since)) continue;
      total += _toDouble(order['total']);
      count++;
    }

    final average = total / 3;
    var tier = clubTiers.first;
    for (final entry in clubTierMonthlyThresholds.entries) {
      if (average >= entry.value) tier = entry.key;
    }
    return ClubSpendSuggestion(
      monthlyAverage: average,
      tier: tier,
      orderCount: count,
    );
  }
}

String _phoneDigits(String value) {
  final digits = value.replaceAll(RegExp('[^0-9]'), '');
  if (digits.length <= 9) return digits;
  return digits.substring(digits.length - 9);
}

double _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse('${value ?? ''}') ?? 0;
}

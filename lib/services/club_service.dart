import 'package:supabase_flutter/supabase_flutter.dart';

const clubPendingStatus = 'قيد المراجعة';
const clubApprovedStatus = 'تمت الموافقة';
const clubRejectedStatus = 'مرفوض';

const clubTiers = <String>['فضي', 'ذهبي', 'بلاتيني'];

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
}

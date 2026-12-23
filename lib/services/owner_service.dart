import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/owner_order.dart';
import 'prescription_service.dart';

class OwnerService {
  OwnerService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<bool> isOwner() async {
    try {
      final result = await _client.rpc('is_bmp_owner');
      return result == true;
    } catch (_) {
      return false;
    }
  }

  Future<List<OwnerOrder>> recentOrders({
    String? branchId,
    int limit = 50,
  }) async {
    final result = await _client.rpc(
      'owner_recent_orders',
      params: {
        'p_branch_id': branchId,
        'p_limit': limit,
      },
    );

    if (result is! List) return const <OwnerOrder>[];

    return result
        .whereType<Map>()
        .map((row) => OwnerOrder.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<void> setStatus(String orderId, String status) async {
    await _client.rpc(
      'owner_set_order_status',
      params: {
        'p_order_id': orderId,
        'p_status': status,
      },
    );
  }

  Future<List<PrescriptionRecord>> recentPrescriptions({
    String? branchId,
    int limit = 50,
  }) async {
    final result = await _client.rpc(
      'owner_recent_prescriptions',
      params: {
        'p_branch_id': branchId,
        'p_limit': limit,
      },
    );

    if (result is! List) return const <PrescriptionRecord>[];

    return result
        .whereType<Map>()
        .map((row) => PrescriptionRecord.fromRow(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<void> updatePrescription({
    required String id,
    required String notes,
    double? total,
  }) async {
    await _client.rpc(
      'owner_update_prescription',
      params: {
        'p_id': id,
        'p_notes': notes,
        'p_total': total,
      },
    );
  }

  Future<String?> prescriptionImageUrl(String path) async {
    if (path.isEmpty) return null;
    try {
      return await _client.storage
          .from(PrescriptionService.bucket)
          .createSignedUrl(path, 600);
    } catch (_) {
      return null;
    }
  }
}

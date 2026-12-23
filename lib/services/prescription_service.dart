import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

class PrescriptionRecord {
  const PrescriptionRecord({
    required this.id,
    required this.branchId,
    required this.imagePath,
    required this.status,
    required this.createdAt,
    this.customerPhone = '',
    this.notes = '',
    this.pharmacistNotes = '',
    this.quotedTotal,
  });

  final String id;
  final String branchId;
  final String imagePath;
  final String status;
  final DateTime createdAt;
  final String customerPhone;
  final String notes;
  final String pharmacistNotes;
  final double? quotedTotal;

  factory PrescriptionRecord.fromRow(Map<String, dynamic> row) {
    final rawTotal = row['quoted_total'];
    return PrescriptionRecord(
      id: '${row['id'] ?? ''}',
      branchId: '${row['branch_id'] ?? ''}',
      imagePath: '${row['image_path'] ?? ''}',
      status: '${row['status'] ?? 'pending'}',
      createdAt:
          DateTime.tryParse('${row['created_at'] ?? ''}')?.toLocal() ??
              DateTime.now(),
      customerPhone: '${row['customer_phone'] ?? ''}',
      notes: '${row['notes'] ?? ''}',
      pharmacistNotes: '${row['pharmacist_notes'] ?? ''}',
      quotedTotal: rawTotal == null
          ? null
          : (rawTotal is num
              ? rawTotal.toDouble()
              : double.tryParse(rawTotal.toString())),
    );
  }

  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'قيد المراجعة';
      case 'reviewing':
        return 'جارٍ مراجعة الصيدلي';
      case 'approved':
        return 'تمت الموافقة';
      case 'prepared':
        return 'تم التجهيز';
      case 'rejected':
        return 'مرفوضة';
      default:
        return status;
    }
  }
}

class PrescriptionService {
  PrescriptionService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  static const bucket = 'prescriptions';

  Future<PrescriptionRecord> submit({
    required File imageFile,
    required String branchId,
    required String customerPhone,
    String notes = '',
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('سجّل الدخول أولًا لإرسال الروشتة.');
    }

    if (branchId.trim().isEmpty) {
      throw Exception('تعذر تحديد الفرع. اختر الفرع وحاول تاني.');
    }

    final ext = imageFile.path.contains('.')
        ? imageFile.path.split('.').last.toLowerCase()
        : 'jpg';
    final safeExt = (ext == 'png' || ext == 'webp' || ext == 'jpeg') ? ext : 'jpg';
    final storagePath =
        '${user.id}/${DateTime.now().millisecondsSinceEpoch}.$safeExt';

    final bytes = await imageFile.readAsBytes();
    await _client.storage.from(bucket).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: safeExt == 'png' ? 'image/png' : 'image/jpeg',
            upsert: false,
          ),
        );

    var row = Map<String, dynamic>.from(
      await _client
          .from('prescriptions')
          .insert({
            'user_id': user.id,
            'branch_id': branchId,
            'image_path': storagePath,
            'customer_phone': customerPhone.trim(),
            'notes': notes.trim(),
            'status': 'pending',
          })
          .select()
          .single(),
    );

    // A row without a branch is invisible to the branch owner, so write the
    // branch again if the insert came back without one.
    if ('${row['branch_id'] ?? ''}'.trim().isEmpty) {
      try {
        row = Map<String, dynamic>.from(
          await _client
              .from('prescriptions')
              .update({'branch_id': branchId})
              .eq('id', row['id'])
              .select()
              .single(),
        );
      } catch (_) {
        // Keep the row; the owner panel lists branch-less rows too.
      }
    }

    return PrescriptionRecord.fromRow(row);
  }

  /// Short-lived signed URL for a stored prescription image.
  ///
  /// Returns null when there is no path; throws when the storage layer
  /// refuses, so a caller can show the real reason instead of a blank tile.
  Future<String?> imageUrl(String path, {int expiresIn = 600}) {
    if (path.isEmpty) return Future<String?>.value(null);
    return _client.storage
        .from(bucket)
        .createSignedUrl(path, expiresIn);
  }

  Future<List<PrescriptionRecord>> myPrescriptions() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];

    final rows = await _client
        .from('prescriptions')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(30);

    return (rows as List)
        .whereType<Map>()
        .map((e) => PrescriptionRecord.fromRow(Map<String, dynamic>.from(e)))
        .toList();
  }
}

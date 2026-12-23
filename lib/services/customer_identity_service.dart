import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerIdentityService {
  CustomerIdentityService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Map<String, String> metadataValues() {
    final metadata =
        _client.auth.currentUser?.userMetadata ?? const <String, dynamic>{};
    return {
      'full_name': (metadata['full_name'] ?? '').toString().trim(),
      'phone': (metadata['phone'] ?? '').toString().trim(),
    };
  }

  Future<bool> save({String? fullName, String? phone}) async {
    final name = (fullName ?? '').trim();
    final number = (phone ?? '').trim();
    if (name.isEmpty && number.isEmpty) return false;

    try {
      await _client.rpc(
        'save_customer_identity',
        params: {
          'p_full_name': name.isEmpty ? null : name,
          'p_phone': number.isEmpty ? null : number,
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> syncFromAuth() async {
    final values = metadataValues();
    return save(
      fullName: values['full_name'],
      phone: values['phone'],
    );
  }
}

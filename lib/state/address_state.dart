import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/customer_address.dart';

class AddressState extends ChangeNotifier {
  final List<CustomerAddress> _addresses = [];
  String? selectedId;
  bool loading = false;
  bool syncedWithServer = false;

  SupabaseClient get _client => Supabase.instance.client;

  List<CustomerAddress> get addresses => List.unmodifiable(_addresses);

  CustomerAddress? get selected {
    for (final address in _addresses) {
      if (address.id == selectedId) return address;
    }
    return _addresses.isEmpty ? null : _addresses.first;
  }

  Future<void> loadRemote() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      syncedWithServer = false;
      notifyListeners();
      return;
    }

    loading = true;
    notifyListeners();
    try {
      final rows = await _client
          .from('customer_addresses')
          .select()
          .eq('user_id', user.id)
          .order('is_default', ascending: false)
          .order('created_at', ascending: false);

      final loaded = (rows as List)
          .whereType<Map>()
          .map((e) => CustomerAddress.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      _addresses
        ..clear()
        ..addAll(loaded);

      if (_addresses.isNotEmpty) {
        final hasSelected = _addresses.any((a) => a.id == selectedId);
        if (!hasSelected) {
          selectedId = _addresses.first.id;
        }
      } else {
        selectedId = null;
      }
      syncedWithServer = true;
    } catch (_) {
      // Keep local addresses if table migration is not yet applied or offline.
      syncedWithServer = false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void add(CustomerAddress address) {
    _addresses.add(address);
    selectedId ??= address.id;
    notifyListeners();
  }

  Future<bool> addAndPersist(CustomerAddress address) async {
    final user = _client.auth.currentUser;
    if (user != null) {
      try {
        final inserted = await _client
            .from('customer_addresses')
            .insert(address.toInsertJson(user.id))
            .select()
            .single();
        final saved =
            CustomerAddress.fromJson(Map<String, dynamic>.from(inserted));
        _addresses.insert(0, saved);
        selectedId = saved.id;
        syncedWithServer = true;
        notifyListeners();
        return true;
      } catch (_) {
        syncedWithServer = false;
      }
    }

    add(address);
    selectedId = address.id;
    notifyListeners();
    return false;
  }

  void select(String id) {
    selectedId = id;
    notifyListeners();
  }

  void remove(String id) {
    _addresses.removeWhere((a) => a.id == id);
    if (selectedId == id) {
      selectedId = _addresses.isEmpty ? null : _addresses.first.id;
    }
    notifyListeners();
  }

  /// Removes the address here and on the server.
  ///
  /// Returns false when the server refused the delete: the address is gone
  /// from this screen but will come back on the next load, so the caller has
  /// to say that instead of showing a clean removal.
  Future<bool> removeAndPersist(String id) async {
    final user = _client.auth.currentUser;
    var removedOnServer = true;
    if (user != null && syncedWithServer) {
      try {
        await _client
            .from('customer_addresses')
            .delete()
            .eq('id', id)
            .eq('user_id', user.id);
      } catch (_) {
        removedOnServer = false;
      }
    }
    remove(id);
    return removedOnServer;
  }
}

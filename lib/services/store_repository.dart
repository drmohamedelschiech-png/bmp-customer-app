import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/product.dart';
import '../state/app_state.dart';

class StoreBranchInfo {
  const StoreBranchInfo({
    required this.id,
    required this.name,
    this.code = '',
    this.address = '',
  });

  final String id;
  final String name;
  final String code;
  final String address;
}

class StoreRepository {
  StoreRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<StoreBranchInfo>> loadActiveBranches() async {
    final rows = await _client
        .from('branches')
        .select('id, name, code, address')
        .eq('active', true);

    return (rows as List)
        .whereType<Map>()
        .map(
          (row) => StoreBranchInfo(
            id: '${row['id'] ?? ''}',
            name: '${row['name'] ?? ''}',
            code: '${row['code'] ?? ''}',
            address: '${row['address'] ?? ''}',
          ),
        )
        .where((b) => b.id.isNotEmpty)
        .toList();
  }

  Future<String> resolveBranchId(String branchName) async {
    final target = branchName.trim().toLowerCase();
    try {
      final branches = await loadActiveBranches();
      for (final b in branches) {
        if (b.name.trim().toLowerCase() == target ||
            b.code.trim().toLowerCase() == target ||
            b.name.trim().toLowerCase().contains(target)) {
          return b.id;
        }
      }
    } catch (_) {
      // Fallback below when offline or RLS blocks branches lookup.
    }
    return AppState.fallbackBranchIds[branchName] ??
        AppState.fallbackBranchIds['خسرو']!;
  }

  Future<List<Product>> loadBranchProducts(String branchName) async {
    final branchId = await resolveBranchId(branchName);
    final response = await _client
        .from('products')
        .select(
          'id,name,category,description,selling_price,'
          'inventory!inner(quantity,reserved_quantity,branch_id)',
        )
        .eq('is_active', true)
        .eq('inventory.branch_id', branchId);

    final loaded = <Product>[];
    for (final raw in (response as List)) {
      if (raw is! Map) continue;
      final row = Map<String, dynamic>.from(raw);
      final inventoryRows = row['inventory'] as List? ?? const [];

      double available = 0;
      for (final inv in inventoryRows) {
        if (inv is! Map) continue;
        final qty = inv['quantity'] is num
            ? (inv['quantity'] as num).toDouble()
            : double.tryParse('${inv['quantity']}') ?? 0;
        final reserved = inv['reserved_quantity'] is num
            ? (inv['reserved_quantity'] as num).toDouble()
            : double.tryParse('${inv['reserved_quantity']}') ?? 0;
        available += qty - reserved;
      }

      if (available > 0) {
        loaded.add(Product.fromJson(row, availableQuantity: available));
      }
    }

    return loaded;
  }
}

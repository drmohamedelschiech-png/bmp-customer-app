import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/product.dart';
import '../state/app_state.dart';
import '../state/cart_state.dart';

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

    final availability = await _client
        .from('inventory_available')
        .select('product_id')
        .eq('branch_id', branchId);

    final availableIds = <String>{};
    for (final raw in (availability as List)) {
      if (raw is! Map) continue;
      final id = raw['product_id'];
      if (id != null) availableIds.add('$id');
    }
    if (availableIds.isEmpty) return <Product>[];

    final response = await _client
        .from('products')
        .select('id,name,category,description,selling_price')
        .eq('is_active', true)
        .inFilter('id', availableIds.toList());

    final loaded = <Product>[];
    for (final raw in (response as List)) {
      if (raw is! Map) continue;
      final row = Map<String, dynamic>.from(raw);
      loaded.add(
        Product.fromJson(
          row,
          availableQuantity: CartState.maxPerItem.toDouble(),
        ),
      );
    }

    return loaded;
  }
}

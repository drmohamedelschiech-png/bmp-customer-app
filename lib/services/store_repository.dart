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

  static const int _pageSize = 1000;

  Future<List<Product>> searchBranchProducts(
    String branchName,
    String query, {
    int limit = 60,
  }) async {
    final term = query.trim();
    if (term.isEmpty) return const <Product>[];

    final branchId = await resolveBranchId(branchName);
    final rows = await _client
        .from('store_products')
        .select('id,name,category,description,selling_price')
        .eq('branch_id', branchId)
        .ilike('name', '%$term%')
        .limit(limit);

    return (rows as List)
        .whereType<Map>()
        .map(
          (row) => Product.fromJson(
            Map<String, dynamic>.from(row),
            availableQuantity: CartState.maxPerItem.toDouble(),
          ),
        )
        .toList();
  }

  Future<List<Product>> loadBranchProducts(String branchName) async {
    final branchId = await resolveBranchId(branchName);

    final loaded = <Product>[];
    var from = 0;
    var more = true;
    while (more) {
      final page = await _client
          .from('store_products')
          .select('id,name,category,description,selling_price')
          .eq('branch_id', branchId)
          .range(from, from + _pageSize - 1);

      final rows = (page as List).whereType<Map>().toList();
      for (final row in rows) {
        loaded.add(
          Product.fromJson(
            Map<String, dynamic>.from(row),
            availableQuantity: CartState.maxPerItem.toDouble(),
          ),
        );
      }

      more = rows.length == _pageSize;
      from += _pageSize;
    }

    return loaded;
  }
}

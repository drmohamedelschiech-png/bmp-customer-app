import '../models/branch.dart';
import 'api_client.dart';

class BranchService {
  BranchService(this.api);
  final ApiClient api;

  Future<List<Branch>> getActiveBranches() async {
    final result = await api.get('/branches');
    final rows = result is List ? result : (result is Map ? result['items'] : null);
    if (rows is! List) throw ApiException('صيغة بيانات الفروع غير متوقعة.');
    return rows.whereType<Map>().map((row) => Branch.fromJson(Map<String, dynamic>.from(row))).toList();
  }
}

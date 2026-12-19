import 'package:supabase_flutter/supabase_flutter.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;

  factory AppNotification.fromRow(Map<String, dynamic> row) {
    final raw = '${row['created_at'] ?? ''}';
    return AppNotification(
      id: '${row['id'] ?? ''}',
      title: '${row['title'] ?? ''}',
      body: '${row['body'] ?? ''}',
      createdAt: DateTime.tryParse(raw)?.toLocal() ?? DateTime.now(),
      isRead: row['read_at'] != null,
    );
  }
}

class NotificationService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<int> unreadCount() async {
    final rows = await _client
        .from('notifications')
        .select('id')
        .filter('read_at', 'is', null);
    return (rows as List).length;
  }

  Future<List<AppNotification>> latest({int limit = 50}) async {
    final rows = await _client
        .from('notifications')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List)
        .map((e) => AppNotification.fromRow(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> markAllRead() async {
    await _client
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .filter('read_at', 'is', null);
  }
}

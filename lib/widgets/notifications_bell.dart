import 'package:flutter/material.dart';

import '../screens/notifications_screen.dart';
import '../services/notification_service.dart';

class NotificationsBell extends StatefulWidget {
  const NotificationsBell({super.key});

  @override
  State<NotificationsBell> createState() => _NotificationsBellState();
}

class _NotificationsBellState extends State<NotificationsBell> {
  final service = NotificationService();

  /// The unread count, or null when it could not be loaded.
  ///
  /// A zero here has to mean a quiet inbox. If the count cannot be fetched
  /// the bell shows a plain dot with no number, so a failed load never reads
  /// as "nothing happened".
  int? unread;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final count = await service.unreadCount();
      if (mounted) setState(() => unread = count);
    } catch (_) {
      if (mounted) setState(() => unread = null);
    }
  }

  Future<void> _open() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final count = unread;
    return IconButton(
      onPressed: _open,
      tooltip: count == null
          ? 'الإشعارات: تعذر تحميل عدد الإشعارات. اضغط للمحاولة.'
          : 'الإشعارات',
      icon: count == null
          ? const Badge(
              smallSize: 9,
              backgroundColor: Color(0xFF9E3B3B),
              child: Icon(
                Icons.notifications_none,
                color: Color(0xFF10213D),
              ),
            )
          : Badge(
              isLabelVisible: count > 0,
              label: Text(count > 99 ? '99+' : '$count'),
              child: const Icon(
                Icons.notifications_none,
                color: Color(0xFF10213D),
              ),
            ),
    );
  }
}

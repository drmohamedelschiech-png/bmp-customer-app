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
  int unread = 0;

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
      if (mounted) setState(() => unread = 0);
    }
  }

  Future<void> _open() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: _open,
        tooltip: 'الإشعارات',
        icon: Badge(
          isLabelVisible: unread > 0,
          label: Text(unread > 99 ? '99+' : '$unread'),
          child: const Icon(
            Icons.notifications_none,
            color: Color(0xFF10213D),
          ),
        ),
      );
}

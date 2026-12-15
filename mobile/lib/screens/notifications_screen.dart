import 'package:flutter/material.dart';

import '../data/api_client.dart';
import '../models.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    required this.api,
    required this.initialNotifications,
    required this.onChanged,
    required this.onOpenMatch,
    super.key,
  });

  final ApiClient api;
  final List<JsonMap> initialNotifications;
  final Future<void> Function() onChanged;
  final void Function(String matchId) onOpenMatch;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late List<JsonMap> _notifications = widget.initialNotifications;
  bool _markingAll = false;
  String? _markingId;

  Future<void> _reload() async {
    try {
      final result = await widget.api.get('/bootstrap');
      if (!mounted) return;
      setState(() => _notifications = mapList(result['notifications']));
      await widget.onChanged();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _markRead(String id) async {
    setState(() => _markingId = id);
    try {
      await widget.api.patch('/notifications/$id/read');
      await _reload();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _markingId = null);
    }
  }

  Future<void> _openMatchNotification(JsonMap notification) async {
    final matchId = stringValue(notification['matchId']);
    if (matchId.isEmpty) return;
    final id = stringValue(notification['id']);
    try {
      if (notification['read'] != true) {
        await widget.api.patch('/notifications/$id/read');
        await widget.onChanged();
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onOpenMatch(matchId);
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _markAllRead() async {
    setState(() => _markingAll = true);
    try {
      await widget.api.post('/notifications/read-all');
      await _reload();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _dateLabel(dynamic value) {
    final date = DateTime.tryParse(stringValue(value))?.toLocal();
    if (date == null) return '';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final unread = _notifications.where((item) => item['read'] != true).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificações'),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: _markingAll ? null : _markAllRead,
              child: _markingAll
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Marcar todas como lidas'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: _notifications.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 150),
                  Icon(
                    Icons.notifications_none_rounded,
                    size: 42,
                    color: Color(0xFF8290A5),
                  ),
                  SizedBox(height: 14),
                  Center(child: Text('Você está em dia.')),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _notifications.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final notification = _notifications[index];
                  final id = stringValue(notification['id']);
                  final matchId = stringValue(notification['matchId']);
                  final read = notification['read'] == true;
                  return Card(
                    child: ListTile(
                      onTap: matchId.isEmpty
                          ? null
                          : () => _openMatchNotification(notification),
                      leading: CircleAvatar(
                        backgroundColor: read
                            ? const Color(0xFFF1F3F7)
                            : const Color(0xFFF1EDFF),
                        child: Icon(
                          read
                              ? Icons.notifications_none_rounded
                              : Icons.notifications_active_outlined,
                          color: read
                              ? const Color(0xFF8290A5)
                              : const Color(0xFF6036D9),
                        ),
                      ),
                      title: Text(
                        stringValue(notification['title'], 'Atualização'),
                        style: TextStyle(
                          fontWeight: read ? FontWeight.w600 : FontWeight.w800,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(stringValue(notification['message'])),
                            if (_dateLabel(
                              notification['createdAt'],
                            ).isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  _dateLabel(notification['createdAt']),
                                  style: const TextStyle(
                                    color: Color(0xFF8290A5),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      trailing: matchId.isNotEmpty
                          ? const Icon(Icons.arrow_forward_rounded)
                          : read
                          ? null
                          : IconButton(
                              tooltip: 'Marcar como lida',
                              onPressed: _markingId == id
                                  ? null
                                  : () => _markRead(id),
                              icon: _markingId == id
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.check_circle_outline),
                            ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

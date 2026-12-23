import 'package:flutter/material.dart';

import '../services/club_service.dart';

class OwnerClubPanel extends StatefulWidget {
  const OwnerClubPanel({super.key, this.service});

  final ClubService? service;

  @override
  State<OwnerClubPanel> createState() => _OwnerClubPanelState();
}

class _OwnerClubPanelState extends State<OwnerClubPanel> {
  late final ClubService _service = widget.service ?? ClubService();
  late Future<List<ClubRequest>> _requests = _service.pendingRequests();

  void _reload() {
    setState(() {
      _requests = _service.pendingRequests();
    });
  }

  Future<void> _approve(ClubRequest request, String tier) async {
    try {
      await _service.approve(request.id, tier);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم تفعيل عضوية ${request.fullName}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر التفعيل: $error')),
      );
    }
  }

  Future<void> _reject(ClubRequest request) async {
    try {
      await _service.reject(request.id);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم رفض طلب ${request.fullName}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر الرفض: $error')),
      );
    }
  }

  void _pickTier(ClubRequest request) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'فئة عضوية ${request.fullName}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            for (final tier in clubTiers)
              ListTile(
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(tier),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _approve(request, tier);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ClubRequest>>(
      future: _requests,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'تعذر تحميل طلبات العضوية.\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final requests = snapshot.data ?? const <ClubRequest>[];
        if (requests.isEmpty) {
          return const Center(child: Text('مفيش طلبات عضوية جديدة.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: requests.length,
          itemBuilder: (context, i) {
            final request = requests[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.fullName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('الموبايل: ${request.phone}'),
                    Text('العنوان: ${request.address}'),
                    Text('أفراد البيت: ${request.householdSize}'),
                    if (request.monthlyMedicines.isNotEmpty)
                      Text('الأدوية: ${request.monthlyMedicines}'),
                    Text('التاريخ: ${request.createdAt}'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () => _pickTier(request),
                            child: const Text('موافقة'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _reject(request),
                            child: const Text('رفض'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

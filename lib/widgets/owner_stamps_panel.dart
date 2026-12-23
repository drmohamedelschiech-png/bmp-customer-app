import 'package:flutter/material.dart';

import '../services/stamp_service.dart';
import '../state/app_state.dart';

class OwnerStampsPanel extends StatefulWidget {
  const OwnerStampsPanel({super.key, required this.app, this.service});

  final AppState app;
  final StampService? service;

  @override
  State<OwnerStampsPanel> createState() => _OwnerStampsPanelState();
}

class _OwnerStampsPanelState extends State<OwnerStampsPanel> {
  late final StampService _service = widget.service ?? StampService();
  final searchController = TextEditingController();

  List<StampCustomer>? results;
  bool searching = false;
  String? error;
  String? busyUserId;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = searchController.text.trim();
    if (query.length < 3) {
      setState(() => error = 'اكتب ٣ حروف على الأقل من الاسم أو رقم الموبايل.');
      return;
    }
    setState(() {
      searching = true;
      error = null;
    });
    try {
      final found = await _service.searchCustomers(query);
      if (!mounted) return;
      setState(() => results = found);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = 'تعذر البحث: $e');
    } finally {
      if (mounted) setState(() => searching = false);
    }
  }

  Future<void> _addStamp(StampCustomer customer) async {
    setState(() => busyUserId = customer.userId);
    try {
      final count = await _service.add(
        customer.userId,
        widget.app.selectedBranchId,
      );
      if (!mounted) return;
      await _search();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count >= stampsPerCard
                ? 'كارت ${customer.fullName} كامل (١٠ أختام). صفّره بعد ما تسلّمه الهدية.'
                : 'اتضاف ختم. ${customer.fullName} بقى عنده $count من ١٠.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إضافة الختم: $e')),
      );
    } finally {
      if (mounted) setState(() => busyUserId = null);
    }
  }

  Future<void> _resetCard(StampCustomer customer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تصفير الكارت'),
        content: Text(
          'هتمسح كل أختام ${customer.fullName} ويبدأ الكارت من أول وجديد. متأكد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('صفّر'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => busyUserId = customer.userId);
    try {
      await _service.reset(customer.userId);
      if (!mounted) return;
      await _search();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('اتصفّر كارت ${customer.fullName}.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر التصفير: $e')),
      );
    } finally {
      if (mounted) setState(() => busyUserId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final found = results;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text(
          'أختام نادي BMP',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: Color(0xFF10213D),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'ختم على أي فاتورة ٢٠٠ ج.م أو أكتر. عشرة أختام = هدية.',
          style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.5),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: const InputDecoration(
                  labelText: 'ابحث برقم الموبايل أو الاسم',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: searching ? null : _search,
              child: searching
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('بحث'),
            ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 10),
          Text(
            error!,
            style: const TextStyle(color: Color(0xFF9E3B3B), height: 1.5),
          ),
        ],
        const SizedBox(height: 12),
        if (found == null)
          const Text(
            'ابحث عن العميل عشان تشوف أختامه.',
            style: TextStyle(color: Colors.black54),
          )
        else if (found.isEmpty)
          const Text(
            'مفيش عميل بالاسم أو الرقم ده.',
            style: TextStyle(color: Colors.black54),
          )
        else
          for (final customer in found) _customerCard(customer),
      ],
    );
  }

  Widget _customerCard(StampCustomer customer) {
    final busy = busyUserId == customer.userId;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              customer.fullName.isEmpty ? 'عميل' : customer.fullName,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
            if (customer.phone.isNotEmpty)
              Text(
                customer.phone,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < stampsPerCard; i++)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Icon(
                      i < customer.stamps
                          ? Icons.circle
                          : Icons.circle_outlined,
                      size: 14,
                      color: i < customer.stamps
                          ? const Color(0xFFC6A15B)
                          : Colors.black26,
                    ),
                  ),
                const Spacer(),
                Text(
                  '${customer.stamps} / $stampsPerCard',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: busy || customer.stamps >= stampsPerCard
                        ? null
                        : () => _addStamp(customer),
                    child: const Text('ضيف ختم'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy || customer.stamps == 0
                        ? null
                        : () => _resetCard(customer),
                    child: const Text('صفّر الكارت'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

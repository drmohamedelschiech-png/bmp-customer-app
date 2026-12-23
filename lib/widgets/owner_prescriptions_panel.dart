import 'package:flutter/material.dart';

import '../services/owner_service.dart';
import '../services/prescription_service.dart';
import '../state/app_state.dart';

/// Incoming روشتة requests for the branch the owner is looking at.
///
/// The image is shown through a short-lived signed URL from the private
/// `prescriptions` bucket, and the owner writes the reply and the quoted
/// total back to the same row the customer sees.
class OwnerPrescriptionsPanel extends StatefulWidget {
  const OwnerPrescriptionsPanel({super.key, required this.app, this.service});

  final AppState app;
  final OwnerService? service;

  @override
  State<OwnerPrescriptionsPanel> createState() =>
      _OwnerPrescriptionsPanelState();
}

class _OwnerPrescriptionsPanelState extends State<OwnerPrescriptionsPanel> {
  late final OwnerService _service = widget.service ?? OwnerService();
  late Future<List<PrescriptionRecord>> _rows = _load();
  String? _error;

  Future<List<PrescriptionRecord>> _load() async {
    try {
      final rows = await _service.recentPrescriptions(
        branchId: widget.app.selectedBranchId,
      );
      _error = null;
      return rows;
    } catch (error) {
      _error = '$error';
      return const <PrescriptionRecord>[];
    }
  }

  void _reload() {
    setState(() {
      _rows = _load();
    });
  }

  Future<void> _openReply(PrescriptionRecord record) async {
    final notes = TextEditingController(text: record.pharmacistNotes);
    final total = TextEditingController(
      text: record.quotedTotal == null
          ? ''
          : record.quotedTotal!.toStringAsFixed(2),
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'رد على روشتة ${record.customerPhone}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notes,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'رد الصيدلي للعميل',
                hintText: 'مثال: الروشتة متوفرة والتكلفة 185 ج.م',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: total,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'التكلفة التقديرية (ج.م)',
                hintText: '185',
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton(
                onPressed: () async {
                  final value = double.tryParse(total.text.trim());
                  Navigator.of(sheetContext).pop();
                  try {
                    await _service.updatePrescription(
                      id: record.id,
                      notes: notes.text.trim(),
                      total: value,
                    );
                    if (!mounted) return;
                    _reload();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم حفظ الرد للعميل.')),
                    );
                  } catch (error) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('تعذر حفظ الرد: $error')),
                    );
                  }
                },
                child: const Text('حفظ الرد والتكلفة'),
              ),
            ),
          ],
        ),
      ),
    );

    notes.dispose();
    total.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PrescriptionRecord>>(
      future: _rows,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final failure = _error;
        if (failure != null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'تعذر تحميل الروشتات.\n$failure',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('حاول تاني'),
                  ),
                ],
              ),
            ),
          );
        }
        final rows = snapshot.data ?? const <PrescriptionRecord>[];
        if (rows.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'مفيش روشتات جديدة في فرع ${widget.app.selectedBranch}.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            _reload();
            await _rows;
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: rows.length,
            itemBuilder: (context, i) => _card(rows[i]),
          ),
        );
      },
    );
  }

  Widget _card(PrescriptionRecord record) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _thumb(record.imagePath),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.customerPhone.isEmpty
                            ? 'رقم غير مسجل'
                            : record.customerPhone,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_date(record.createdAt)} • ${record.statusLabel}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      if (record.notes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          record.notes,
                          style: const TextStyle(fontSize: 12, height: 1.5),
                        ),
                      ],
                      if (record.pharmacistNotes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'ردك: ${record.pharmacistNotes}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF28764A),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (record.quotedTotal != null)
                  Text(
                    '${record.quotedTotal!.toStringAsFixed(2)} ج.م',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                const Spacer(),
                FilledButton.tonal(
                  onPressed: () => _openReply(record),
                  child: const Text('رد وتكلفة'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumb(String path) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 78,
        height: 78,
        child: FutureBuilder<String?>(
          future: _service.prescriptionImageUrl(path),
          builder: (context, snapshot) {
            final url = snapshot.data;
            if (url == null) {
              return Container(
                color: const Color(0xFFF5EFE2),
                child: const Icon(
                  Icons.description_outlined,
                  color: Color(0xFFC6A15B),
                ),
              );
            }
            return Image.network(url, fit: BoxFit.cover);
          },
        ),
      ),
    );
  }

  String _date(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }
}

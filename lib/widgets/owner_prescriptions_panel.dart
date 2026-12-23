import 'package:flutter/material.dart';

import '../services/owner_service.dart';
import 'prescription_viewer.dart';
import '../services/prescription_service.dart';
import '../state/app_state.dart';

/// Incoming روشتة requests for the branch the owner is looking at.
///
/// The image is shown through a short-lived signed URL from the private
/// `prescriptions` bucket, and the owner writes the reply and the quoted
/// total back to the same row the customer sees. When an image cannot be
/// shown, the row says why and shows the stored path instead of staying
/// silent.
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
                _PrescriptionImage(
                  record: record,
                  sign: _service.prescriptionImageUrl,
                ),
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
                      if (record.branchId.trim().isEmpty) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'الفرع: غير محدد',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF9E3B3B),
                          ),
                        ),
                      ],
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

  String _date(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }
}

/// The prescription photo, signed once and shown with a real error when the
/// storage layer or the network refuses it.
class _PrescriptionImage extends StatefulWidget {
  const _PrescriptionImage({required this.record, required this.sign});

  final PrescriptionRecord record;
  final Future<String?> Function(String path) sign;

  @override
  State<_PrescriptionImage> createState() => _PrescriptionImageState();
}

class _PrescriptionImageState extends State<_PrescriptionImage> {
  static const double _size = 92;

  String? _url;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final url = await widget.sign(widget.record.imagePath);
      if (!mounted) return;
      setState(() {
        _url = url;
        _loading = false;
        if (url == null) {
          _error = widget.record.imagePath.isEmpty
              ? 'الروشتة دي محفوظة بدون مسار صورة.'
              : 'التخزين رفض إنشاء رابط للصورة.';
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _url = null;
        _loading = false;
        _error = '$error';
      });
    }
  }

  String _caption() {
    final phone = widget.record.customerPhone.isEmpty
        ? 'رقم غير مسجل'
        : widget.record.customerPhone;
    final d = widget.record.createdAt;
    String two(int n) => n.toString().padLeft(2, '0');
    return '$phone • ${two(d.day)}/${two(d.month)}/${d.year} '
        '${two(d.hour)}:${two(d.minute)}';
  }

  void _failFromNetwork() {
    if (_error != null) return;
    setState(() {
      _url = null;
      _error = 'تعذر تحميل الصورة من التخزين.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => PrescriptionViewer.open(
            context,
            path: widget.record.imagePath,
            caption: _caption(),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: _size,
              height: _size,
              child: _content(),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 6),
          SizedBox(
            width: _size,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF9E3B3B),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  widget.record.imagePath.isEmpty
                      ? '(بدون مسار)'
                      : widget.record.imagePath,
                  style: const TextStyle(
                    fontSize: 9,
                    color: Colors.black45,
                  ),
                ),
                TextButton(
                  onPressed: _load,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 28),
                  ),
                  child: const Text(
                    'حاول تاني',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _content() {
    if (_loading) {
      return const ColoredBox(
        color: Color(0xFFF5EFE2),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    final url = _url;
    if (url == null) {
      return const ColoredBox(
        color: Color(0xFFF5EFE2),
        child: Icon(Icons.broken_image_outlined, color: Color(0xFF9E3B3B)),
      );
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _failFromNetwork();
        });
        return const ColoredBox(
          color: Color(0xFFF5EFE2),
          child: Icon(Icons.broken_image_outlined, color: Color(0xFF9E3B3B)),
        );
      },
    );
  }
}

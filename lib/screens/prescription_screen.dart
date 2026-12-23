import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/branch_whatsapp.dart';
import '../services/prescription_service.dart';
import '../services/store_repository.dart';
import '../widgets/prescription_thumb.dart';
import '../widgets/prescription_viewer.dart';
import '../state/app_state.dart';
import '../state/customer_session_state.dart';
import 'otp_login_screen.dart';

class PrescriptionScreen extends StatefulWidget {
  const PrescriptionScreen({
    super.key,
    required this.app,
    required this.session,
  });

  final AppState app;
  final CustomerSessionState session;

  @override
  State<PrescriptionScreen> createState() => _PrescriptionScreenState();
}

class _PrescriptionScreenState extends State<PrescriptionScreen> {
  final picker = ImagePicker();
  final service = PrescriptionService();
  final storeRepo = StoreRepository();
  final phoneController = TextEditingController();
  final notesController = TextEditingController();

  XFile? selectedImage;
  bool submitting = false;
  bool loadingHistory = false;
  String? historyError;
  List<PrescriptionRecord> history = const [];

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSessionChanged);
    _loadHistory();
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    phoneController.dispose();
    notesController.dispose();
    super.dispose();
  }

  void _onSessionChanged() {
    if (widget.session.isAuthenticated) {
      _loadHistory();
    } else if (mounted) {
      setState(() {
        history = const [];
        historyError = null;
      });
    }
  }

  Future<void> _loadHistory() async {
    if (!widget.session.isAuthenticated) return;
    setState(() {
      loadingHistory = true;
      historyError = null;
    });
    try {
      final rows = await service.myPrescriptions();
      if (!mounted) return;
      setState(() => history = rows);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        historyError =
            'تعذر تحميل سجل الروشتات حاليًا. تأكد من تشغيل تحديث قاعدة البيانات.';
      });
    } finally {
      if (mounted) {
        setState(() => loadingHistory = false);
      }
    }
  }

  Future<void> pick(ImageSource source) async {
    final file = await picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 2000,
    );
    if (file != null && mounted) {
      setState(() => selectedImage = file);
    }
  }

  Future<void> _submit() async {
    if (!widget.session.isAuthenticated) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpLoginScreen(session: widget.session),
        ),
      );
      return;
    }

    if (selectedImage == null) {
      _showMsg('اختر أو التقط صورة الروشتة أولًا.');
      return;
    }

    final phone = phoneController.text.trim();
    if (phone.isEmpty) {
      _showMsg('أدخل رقم هاتف للتواصل بعد مراجعة الصيدلي.');
      return;
    }

    setState(() => submitting = true);
    try {
      final branchId =
          await storeRepo.resolveBranchId(widget.app.selectedBranch);
      final record = await service.submit(
        imageFile: File(selectedImage!.path),
        branchId: branchId,
        customerPhone: phone,
        notes: notesController.text,
      );

      final branch = widget.app.selectedBranch;
      final reference =
          record.id.length > 8 ? record.id.substring(0, 8) : record.id;
      final opened = await bmpOpenWhatsApp(
        branch,
        _handoffText(branch, phone, reference),
      );

      if (!mounted) return;
      setState(() {
        selectedImage = null;
        notesController.clear();
      });
      _showMsg(
        opened
            ? 'تم إرسال الروشتة إلى فرع $branch، وفتحنا واتساب الفرع '
                'لتأكيد الإرسال (مرجع $reference).'
            : 'تم إرسال الروشتة إلى فرع $branch. تعذر فتح واتساب '
                'على هذا الجهاز، والفرع شايف الطلب في التطبيق.',
      );
      await _loadHistory();
    } catch (e) {
      if (!mounted) return;
      _showMsg('تعذر إرسال الروشتة: $e');
    } finally {
      if (mounted) {
        setState(() => submitting = false);
      }
    }
  }

  String _handoffText(String branch, String phone, String reference) {
    return 'روشتة جديدة من تطبيق صيدليات BMP\n'
        'الفرع: $branch\n'
        'رقم العميل: $phone\n'
        'مرجع الروشتة: $reference\n'
        'الصورة مرفوعة في التطبيق، برجاء مراجعتها وإبلاغ العميل بالتكلفة.';
  }

  void _showMsg(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'prepared':
        return const Color(0xFF28764A);
      case 'rejected':
        return const Color(0xFF9E3B3B);
      case 'reviewing':
        return const Color(0xFF246B9E);
      default:
        return const Color(0xFFC18A2D);
    }
  }

  String _formatDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} - ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.app, widget.session]),
      builder: (context, _) => RefreshIndicator(
        onRefresh: _loadHistory,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'ارفع الروشتة',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
                color: Color(0xFF10213D),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'صوّر الروشتة لإرسالها إلى فرع ${widget.app.selectedBranch}. '
              'سيقوم الصيدلي بمراجعتها وإبلاغك بالتكلفة والتوفر.',
              style: const TextStyle(height: 1.7, color: Colors.black54),
            ),
            const SizedBox(height: 16),
            Container(
              height: 225,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFEAE3D7)),
              ),
              clipBehavior: Clip.antiAlias,
              child: selectedImage == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.document_scanner_outlined,
                          size: 55,
                          color: Color(0xFFC6A15B),
                        ),
                        SizedBox(height: 12),
                        Text(
                          'لم يتم اختيار صورة بعد',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'تأكد من وضوح اسم الدواء والجرعة',
                          style: TextStyle(fontSize: 12, color: Colors.black45),
                        ),
                      ],
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(
                          File(selectedImage!.path),
                          fit: BoxFit.contain,
                        ),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: IconButton.filledTonal(
                            onPressed: () =>
                                setState(() => selectedImage = null),
                            icon: const Icon(Icons.close),
                            tooltip: 'إزالة الصورة',
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        submitting ? null : () => pick(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('التقاط صورة'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        submitting ? null : () => pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('اختيار صورة'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'رقم الهاتف للتواصل',
                hintText: '01xxxxxxxxx',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'ملاحظات للصيدلي (اختياري)',
                hintText: 'مثال: أريد البديل المتاح أو الاستفسار عن الجرعة',
                prefixIcon: Icon(Icons.note_alt_outlined),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: submitting ? null : _submit,
                icon: submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  widget.session.isAuthenticated
                      ? 'إرسال الروشتة للصيدلي'
                      : 'سجّل الدخول لإرسال الروشتة',
                ),
              ),
            ),
            if (widget.session.isAuthenticated) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'روشتاتي السابقة',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF10213D),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: loadingHistory ? null : _loadHistory,
                    icon: const Icon(Icons.refresh),
                    tooltip: 'تحديث',
                  ),
                ],
              ),
              if (loadingHistory)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (historyError != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      historyError!,
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ),
                )
              else if (history.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'لم ترسل أي روشتات بعد.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
                )
              else
                for (final rx in history)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              PrescriptionThumb(
                                path: rx.imagePath,
                                size: 46,
                                onTap: () => PrescriptionViewer.open(
                                  context,
                                  path: rx.imagePath,
                                  caption: _formatDate(rx.createdAt),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Icon(
                                Icons.medical_information_outlined,
                                color: Color(0xFFC6A15B),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _formatDate(rx.createdAt),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _statusColor(rx.status)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  rx.statusLabel,
                                  style: TextStyle(
                                    color: _statusColor(rx.status),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (rx.notes.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'ملاحظتك: ${rx.notes}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                          if (rx.pharmacistNotes.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'رد الصيدلي: ${rx.pharmacistNotes}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF10213D),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          if (rx.quotedTotal != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'التكلفة التقديرية: ${rx.quotedTotal!.toStringAsFixed(2)} ج.م',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF28764A),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

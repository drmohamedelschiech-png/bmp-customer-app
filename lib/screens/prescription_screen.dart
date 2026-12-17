import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class PrescriptionScreen extends StatefulWidget {
  const PrescriptionScreen({super.key});
  @override
  State<PrescriptionScreen> createState() => _PrescriptionScreenState();
}
class _PrescriptionScreenState extends State<PrescriptionScreen> {
  final picker = ImagePicker();
  XFile? selectedImage;

  Future<void> pick(ImageSource source) async {
    final file = await picker.pickImage(source: source, imageQuality: 85, maxWidth: 2000);
    if (file != null && mounted) setState(() => selectedImage = file);
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('ارفع الروشتة', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: Color(0xFF10213D))),
    const SizedBox(height: 10),
    const Text('صوّر الروشتة أو اختر صورة من جهازك. يجب مراجعتها بواسطة صيدلي قبل اعتمادها.', style: TextStyle(height: 1.7, color: Colors.black54)),
    const SizedBox(height: 20),
    Container(height: 245, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFEAE3D7))),
      clipBehavior: Clip.antiAlias,
      child: selectedImage == null
        ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.document_scanner_outlined, size: 55, color: Color(0xFFC6A15B)), SizedBox(height: 12), Text('لم يتم اختيار صورة بعد', style: TextStyle(fontWeight: FontWeight.bold))])
        : Image.file(File(selectedImage!.path), fit: BoxFit.contain)),
    const SizedBox(height: 14),
    Row(children: [
      Expanded(child: OutlinedButton.icon(onPressed: () => pick(ImageSource.camera), icon: const Icon(Icons.camera_alt_outlined), label: const Text('التقاط صورة'))),
      const SizedBox(width: 10),
      Expanded(child: FilledButton.icon(onPressed: () => pick(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined), label: const Text('اختيار صورة'))),
    ]),
    if (selectedImage != null) ...[
      const SizedBox(height: 12),
      OutlinedButton(onPressed: () => setState(() => selectedImage = null), child: const Text('إزالة الصورة')),
      const SizedBox(height: 8),
      const Text('الصورة محفوظة مؤقتًا داخل واجهة التطبيق فقط. رفعها إلى خادم BMP سيتم بعد اعتماد مسار الرفع الآمن.', style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.6)),
    ],
  ]);
}

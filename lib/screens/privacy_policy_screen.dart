import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سياسة الخصوصية والشروط')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: const [
          _PolicySection(
            title: 'حماية البيانات الشخصية',
            body:
                'تلتزم صيدليات BMP بالحفاظ على سرية بياناتك الشخصية وعناوين التوصيل وسجل طلباتك، ولا تتم مشاركة هذه البيانات مع أي طرف خارجي غير معني بتوصيل أو مراجعة طلبك.',
          ),
          _PolicySection(
            title: 'الروشتات والوصفات الطبية',
            body:
                'يتم تخزين صور الروشتات في مساحة خاصة وآمنة لا يطّلع عليها إلا الصيادلة المعتمدون داخل فروع BMP بغرض مراجعة الصرف الطبي وإبلاغك بالتوافر والتكلفة.',
          ),
          _PolicySection(
            title: 'الأسعار والتوصيل',
            body:
                'الأسعار المعروضة داخل التطبيق استرشادية لحين مراجعة الصيدلي واعتماد الطلب. قد تختلف رسوم التوصيل حسب المنطقة أو وجود خصومات أو تأمين.',
          ),
          _PolicySection(
            title: 'الإلغاء والتواصل',
            body:
                'يمكنك التواصل مباشرةً مع فرع خسرو أو فرع حيدر عبر واتساب من شاشة الحساب للاستفسار عن طلبك أو تعديله قبل بدء التجهيز أو خروج المندوب.',
          ),
        ],
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  const _PolicySection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF10213D),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                style: const TextStyle(height: 1.7, color: Colors.black87),
              ),
            ],
          ),
        ),
      );
}

import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = <List<String>>[
    [
      '١. مين المسؤول عن بياناتك',
      'صيدليات BMP، فرع خسرو وفرع حيدر.\n'
          'للتواصل: واتساب خسرو ٠١٠٥٥٥٩٥٤٨١، واتساب حيدر ٠١٥٥٠٠٨٠٩٩٧.',
    ],
    [
      '٢. البيانات اللي بنجمعها',
      '• بيانات الحساب: البريد الإلكتروني وكلمة السر عند إنشاء الحساب.\n'
          '• بيانات الطلب: الأصناف اللي بتطلبها، الفرع، طريقة الاستلام، '
          'والعنوان لو اخترت التوصيل.\n'
          '• العناوين اللي بتضيفها في حسابك.\n'
          '• صور الروشتة: لو اخترت صورة من الكاميرا أو المعرض، الصورة '
          'بتترفع للفرع اللي هيتجهّز منه طلبك، ومحدش بيشوفها غير '
          'الصيادلة وصاحب الصيدلية، وبتتمسح مع حسابك لو طلبت حذفه.',
    ],
    [
      '٣. بيانات الأدوية الشهرية (بيانات صحية)',
      '• لو طلبت الانضمام لنادي عملاء BMP، بنسألك عن الأدوية اللي بتاخدها '
          'كل شهر، وبنخزّنها في حسابك.\n'
          '• بنستخدمها في حاجتين بس: نفكّرك بموعد أدويتك الشهرية، '
          'ونجهّز طلبك قبل ما تيجي.\n'
          '• البيانات دي مش بتتشارك مع أي حد، ومش بتتباع، ومش بتستخدم '
          'في أي إعلان.\n'
          '• تقدر تطلب مسحها في أي وقت من واتساب الفرع، وبنمسحها من '
          'حسابك على طول.',
    ],
    [
      '٤. بنستخدم البيانات في إيه',
      'تنفيذ طلباتك، والتواصل معاك بخصوص الطلب، وتحسين الخدمة، '
          'ومعرفة الأصناف اللي محتاجين نوفرها.',
    ],
    [
      '٥. مين يقدر يشوفها',
      'موظفو الفرع المسؤول عن طلبك، ومقدّم خدمة الاستضافة اللي بنستخدمه '
          'لتشغيل التطبيق. مفيش مشاركة مع أي طرف تالت لأغراض تسويق.',
    ],
    [
      '٦. مبنبيعش بياناتك',
      'ولا بنأجّرها ولا بنشاركها مع جهات إعلانية.',
    ],
    [
      '٧. مدة الاحتفاظ',
      'بنحتفظ ببيانات حسابك وطلباتك طول ما الحساب شغال، أو للمدة اللي '
          'القانون بيطلبها.',
    ],
    [
      '٨. حقوقك',
      'تقدر تطلب تعديل بياناتك أو حذف حسابك في أي وقت عن طريق واتساب '
          'الفرع، وهننفذ الطلب في مدة معقولة، مع أي بيانات لازم نحتفظ '
          'بها قانونياً.',
    ],
    [
      '٩. الأطفال',
      'التطبيق مش موجه لأطفال تحت ١٨ سنة، ومفيش جمع متعمد لبياناتهم.',
    ],
    [
      '١٠. تغييرات على السياسة',
      'لو حصل تغيير مهم، هنعلمك في التطبيق قبل ما يبدأ التنفيذ.',
    ],
    [
      'الشروط',
      '• الطلب في التطبيق طلب شراء، والفرع بيأكده حسب التوفر.\n'
          '• الأسعار المعروضة استرشادية وبتتأكد وقت التسليم.\n'
          '• استرجاع أو استبدال الأدوية بيتم حسب الضوابط المعمول بها، '
          'وموظف الصيدلية هيوضحلك الحالة قبل التسليم.\n'
          '• التطبيق للبالغين، وأي إساءة استخدام ممكن تؤدي لغلق الحساب.',
    ],
    [
      'ملاحظة',
      'التطبيق في نسخته التجريبية، والخدمات المتاحة فيه بتزيد تدريجياً.',
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سياسة الخصوصية والشروط')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'سياسة الخصوصية والشروط — تطبيق صيدليات BMP',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Color(0xFF10213D),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'آخر تحديث: ٢٣ ديسمبر ٢٠٢٦',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 14),
          for (final section in _sections)
            _PolicySection(title: section[0], body: section[1]),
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
                style: const TextStyle(height: 1.8, color: Colors.black87),
              ),
            ],
          ),
        ),
      );
}

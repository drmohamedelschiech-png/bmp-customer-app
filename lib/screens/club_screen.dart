import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/branch_whatsapp.dart';
import '../services/club_service.dart';
import '../services/customer_identity_service.dart';
import '../services/stamp_service.dart';
import '../state/app_state.dart';

class ClubScreen extends StatefulWidget {
  const ClubScreen({super.key, this.service, this.app});

  final ClubService? service;
  final AppState? app;

  @override
  State<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends State<ClubScreen> {
  late final ClubService _service = widget.service ?? ClubService();
  late final StampService _stampService = StampService();
  late Future<int> _stamps = _stampService.myCount();

  String get _branch => widget.app?.selectedBranch ?? 'خسرو';

  Future<void> _openWhatsApp(String text) async {
    final opened = await launchUrl(
      bmpWhatsAppUri(_branch, text),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح واتساب على هذا الجهاز.')),
      );
    }
  }

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final householdController = TextEditingController();
  final medicinesController = TextEditingController();

  bool consent = false;
  bool busy = false;
  String? error;
  late Future<ClubRequest?> _request = _service.myRequest();

  @override
  void initState() {
    super.initState();
    final values = CustomerIdentityService().metadataValues();
    nameController.text = values['full_name'] ?? '';
    phoneController.text = values['phone'] ?? '';
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    householdController.dispose();
    medicinesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    final address = addressController.text.trim();
    final household = int.tryParse(householdController.text.trim()) ?? 0;
    final medicines = medicinesController.text.trim();

    if (name.length < 3) {
      setState(() => error = 'اكتب اسمك بالكامل.');
      return;
    }

    if (phone.replaceAll(RegExp(r'[^0-9]'), '').length < 10) {
      setState(() => error = 'اكتب رقم موبايل صحيح.');
      return;
    }

    if (address.length < 5) {
      setState(() => error = 'اكتب عنوانك.');
      return;
    }

    if (household < 1) {
      setState(() => error = 'اكتب عدد أفراد البيت.');
      return;
    }

    if (!consent) {
      setState(() {
        error = 'لازم توافق على حفظ بيانات الأدوية قبل الإرسال.';
      });
      return;
    }

    setState(() {
      busy = true;
      error = null;
    });

    try {
      await _service.submit(
        fullName: name,
        phone: phone,
        address: address,
        householdSize: household,
        monthlyMedicines: medicines,
        consent: consent,
      );
      if (!mounted) return;
      setState(() {
        _request = _service.myRequest();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => error = 'تعذر إرسال الطلب: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('نادي BMP'),
      ),
      body: FutureBuilder<ClubRequest?>(
        future: _request,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _message(
              'تعذر تحميل حالة العضوية.\n${snapshot.error}',
            );
          }
          final request = snapshot.data;
          if (request != null) {
            return _statusView(request);
          }
          return _formView();
        },
      ),
    );
  }

  Widget _formView() {
    final signedIn =
        Supabase.instance.client.auth.currentSession != null;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Icon(
          Icons.stars_rounded,
          size: 54,
          color: Color(0xFFC6A15B),
        ),
        const SizedBox(height: 10),
        const Text(
          'عضوية نادي BMP',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Color(0xFF10213D),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'املأ البيانات وابعت طلب العضوية، وفريق BMP هيراجعه ويحدد لك الفئة ورقم الكارت.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, height: 1.6),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: nameController,
          enabled: !busy,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'الاسم بالكامل',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: phoneController,
          enabled: !busy,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'رقم الموبايل',
            hintText: '01xxxxxxxxx',
            prefixIcon: Icon(Icons.phone_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: addressController,
          enabled: !busy,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'العنوان',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: householdController,
          enabled: !busy,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'عدد أفراد البيت',
            prefixIcon: Icon(Icons.groups_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: medicinesController,
          enabled: !busy,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'الأدوية الشهرية (اختياري)',
            hintText: 'اكتب أسماء الأدوية اللي بتاخدها كل شهر',
            prefixIcon: Icon(Icons.medication_outlined),
          ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          value: consent,
          onChanged: busy
              ? null
              : (value) => setState(() => consent = value ?? false),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text(
            'أوافق على حفظ بيانات الأدوية لإرسال تذكير بالصرف، ومش هتتشارك مع أي جهة تانية.',
            style: TextStyle(fontSize: 13, height: 1.5),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(
            error!,
            style: const TextStyle(color: Color(0xFF9E3B3B), height: 1.5),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: busy || !signedIn ? null : _submit,
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('إرسال طلب العضوية'),
          ),
        ),
        if (!signedIn) ...[
          const SizedBox(height: 8),
          const Text(
            'سجّل الدخول الأول من «حسابي» عشان نقدر نربط الطلب بحسابك.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ],
    );
  }

  Widget _statusView(ClubRequest request) {
    if (request.isApproved) {
      return ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _TierCard(
            tier: request.tier,
            cardNumber: request.cardNumber,
            fullName: request.fullName,
          ),
          const SizedBox(height: 14),
          _stampsCard(),
          const SizedBox(height: 14),
          _medicinesCard(request),
        ],
      );
    }

    if (request.isRejected) {
      return _message(
        'طلب العضوية اتوقف. كلّم فرع BMP لو عايز تراجعه تاني.',
      );
    }

    return _message(
      'طلبك قيد المراجعة.\nهيظهر كارت العضوية هنا بعد موافقة فريق BMP.',
    );
  }

  Widget _stampsCard() {
    return FutureBuilder<int>(
      future: _stamps,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        final full = count >= stampsPerCard;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.local_activity_outlined,
                      color: Color(0xFFC6A15B),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'أختام الكارت',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: Color(0xFF10213D),
                        ),
                      ),
                    ),
                    Text(
                      '$count / $stampsPerCard',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < stampsPerCard; i++)
                      Icon(
                        i < count ? Icons.circle : Icons.circle_outlined,
                        size: 20,
                        color: i < count
                            ? const Color(0xFFC6A15B)
                            : Colors.black26,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  full
                      ? 'مبروك! الكارت كامل والهدية جاهزة. '
                          'كلّم الفرع على واتساب عشان تستلمها.'
                      : 'ختم على أي فاتورة ٢٠٠ ج.م أو أكتر. '
                          'لما توصل ١٠ أختام الهدية تبقى جاهزة.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    height: 1.6,
                  ),
                ),
                if (full) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 42,
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _openWhatsApp(
                        'أهلاً BMP، كارت أختامي كامل وعايز أستلم الهدية. '
                        'الفرع: $_branch',
                      ),
                      icon: const Icon(Icons.chat_bubble_outline, size: 18),
                      label: const Text('كلّم الفرع على واتساب'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _medicinesCard(ClubRequest request) {
    final medicines = request.monthlyMedicines.trim();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.medication_outlined,
                  color: Color(0xFFC6A15B),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'أدويتي الشهرية',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: Color(0xFF10213D),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              medicines.isEmpty
                  ? 'مفيش أدوية شهرية مسجلة في عضويتك.'
                  : medicines,
              style: const TextStyle(height: 1.7),
            ),
            if (medicines.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 44,
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _openWhatsApp(
                    'أهلاً BMP، عايز أطلب أدويتي الشهرية:\n'
                    '$medicines\n'
                    'الفرع: $_branch',
                  ),
                  child: const Text('اطلب أدويتي الشهرية'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _message(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(height: 1.7),
        ),
      ),
    );
  }
}

class _TierCard extends StatelessWidget {
  const _TierCard({
    required this.tier,
    required this.cardNumber,
    required this.fullName,
  });

  final String tier;
  final String cardNumber;
  final String fullName;

  static const _silver = [
    Color(0xFFF4F6F8),
    Color(0xFFC9CFD6),
    Color(0xFF9AA2AC),
  ];
  static const _gold = [
    Color(0xFFFBF0D2),
    Color(0xFFE3C173),
    Color(0xFFB8912F),
  ];
  static const _platinum = [
    Color(0xFF2E3338),
    Color(0xFF5A626B),
    Color(0xFFC9D0D6),
  ];
  static const _default = [
    Color(0xFF10213D),
    Color(0xFF263F64),
    Color(0xFF3C5A85),
  ];

  List<Color> get _colors {
    switch (tier) {
      case 'فضي':
        return _silver;
      case 'ذهبي':
        return _gold;
      case 'بلاتيني':
        return _platinum;
      default:
        return _default;
    }
  }

  bool get _dark => tier == 'بلاتيني' || tier.isEmpty;

  @override
  Widget build(BuildContext context) {
    final foreground = _dark ? Colors.white : const Color(0xFF10213D);
    final label = tier.isEmpty ? 'عضو' : tier;
    return Container(
      height: 196,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: _colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -50,
            top: -60,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: .14),
              ),
            ),
          ),
          Positioned(
            left: -30,
            bottom: -70,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: .06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _dark
                            ? Colors.white
                            : const Color(0xFF10213D),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'BMP',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          letterSpacing: 1.2,
                          color: _dark
                              ? const Color(0xFF10213D)
                              : Colors.white,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .28),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: foreground.withValues(alpha: .25),
                        ),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: foreground,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  cardNumber.isEmpty ? 'BMP' : cardNumber,
                  style: TextStyle(
                    fontSize: 19,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w800,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: foreground.withValues(alpha: .85),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'عائلتك الثانية',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1,
                    color: foreground.withValues(alpha: .7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

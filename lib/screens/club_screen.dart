import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/club_service.dart';
import '../services/customer_identity_service.dart';

class ClubScreen extends StatefulWidget {
  const ClubScreen({super.key, this.service});

  final ClubService? service;

  @override
  State<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends State<ClubScreen> {
  late final ClubService _service = widget.service ?? ClubService();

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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(
                    Icons.badge_outlined,
                    size: 46,
                    color: Color(0xFFC6A15B),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'كارت عضوية نادي BMP',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF10213D),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    request.tier.isEmpty ? 'عضو' : request.tier,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF9A793B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    request.cardNumber,
                    style: const TextStyle(
                      fontSize: 18,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    request.fullName,
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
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

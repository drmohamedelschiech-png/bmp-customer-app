import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../services/club_service.dart';
import '../services/stamp_service.dart';
import '../widgets/club_card.dart';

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

  /// Opens the tier sheet with a suggested tier worked out from the
  /// customer's own spending. The owner still picks the tier himself, and a
  /// tier that is still inside its three months can only move if he says so.
  Future<void> _pickTier(ClubRequest request) async {
    ClubSpendSuggestion? suggestion;
    Map<String, dynamic> lock = const <String, dynamic>{};
    try {
      suggestion = await _service.suggestTier(request.phone);
    } catch (_) {
      suggestion = null;
    }
    try {
      lock = await _service.tierLock(request.id);
    } catch (_) {
      lock = const <String, dynamic>{};
    }
    if (!mounted) return;

    final currentTier = '${lock['tier'] ?? request.tier}';
    final setAt =
        DateTime.tryParse('${lock['tier_set_at'] ?? request.tierSetAt}');
    final lockedUntil =
        setAt == null ? null : DateTime(setAt.year, setAt.month + 3, setAt.day);
    final locked = lock['locked'] == true && lockedUntil != null;
    final suggested = suggestion?.tier;

    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Column(
                children: [
                  Text(
                    'فئة عضوية ${request.fullName}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    suggestion == null
                        ? 'مش قادر أحسب مشترياته دلوقتي، اختار الفئة بنفسك.'
                        : 'متوسط مشترياته في آخر ٣ شهور: '
                            '${suggestion.monthlyAverage.round()} ج.م في الشهر '
                            '(عدد الطلبات: ${suggestion.orderCount})',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                      height: 1.5,
                    ),
                  ),
                  if (locked)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'الفئة الحالية: $currentTier · متقفلة لحد '
                        '${lockedUntil.day}/${lockedUntil.month}/${lockedUntil.year}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          height: 1.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            for (final tier in clubTiers)
              ListTile(
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(tier),
                subtitle: Text(
                  '${clubTierMonthlyThresholds[tier]} ج.م في الشهر',
                ),
                trailing: tier == suggested
                    ? const Chip(label: Text('المقترح'))
                    : null,
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  if (locked && tier != currentTier) {
                    final ok = await _confirmTierOverride(request, lockedUntil);
                    if (!ok) return;
                    await _forceTier(request, tier);
                    return;
                  }
                  await _approve(request, tier);
                },
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Text(
                'الفئة بتتثبت ٣ شهور من تاريخ الموافقة.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.black45),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmTierOverride(ClubRequest request, DateTime until) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('الفئة متقفلة'),
        content: Text(
          'فئة ${request.fullName} متقفلة لحد '
          '${until.day}/${until.month}/${until.year}.'
          '\n'
          'تحب تغيّرها قبل الميعاد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('سيبها'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('غيّرها بأمرك'),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  Future<void> _forceTier(ClubRequest request, String tier) async {
    try {
      await _service.forceTier(request.id, tier);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم تغيير فئة ${request.fullName} إلى $tier')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تغيير الفئة: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const IssueCardSection(),
        const Divider(height: 1),
        Expanded(child: _requestsList()),
      ],
    );
  }

  Widget _requestsList() {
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

class IssueCardSection extends StatefulWidget {
  const IssueCardSection({super.key, this.service});

  final StampService? service;

  @override
  State<IssueCardSection> createState() => _IssueCardSectionState();
}

class _IssueCardSectionState extends State<IssueCardSection> {
  late final StampService _service = widget.service ?? StampService();
  final searchController = TextEditingController();

  List<StampCustomer>? results;
  bool searching = false;
  bool issuing = false;
  String? error;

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

  Future<void> _pickTier(StampCustomer customer) async {
    final tier = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'فئة كارت ${customer.fullName}',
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
                onTap: () => Navigator.of(sheetContext).pop(tier),
              ),
          ],
        ),
      ),
    );
    if (tier == null) return;

    setState(() => issuing = true);
    try {
      final cardNumber = await _service.issueCard(
        userId: customer.userId,
        tier: tier,
        fullName: customer.fullName,
        phone: customer.phone,
      );
      if (!mounted) return;
      await _search();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cardNumber.isEmpty
                ? 'الخادم لم يرجع رقم كارت. راجع الإصدار.'
                : 'اتصدر كارت $tier لـ ${customer.fullName}: $cardNumber',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إصدار الكارت: $e')),
      );
    } finally {
      if (mounted) setState(() => issuing = false);
    }
  }

  /// Draws this customer's card, front and back, off screen and sends it out
  /// as one image and one PDF so he can forward it on WhatsApp or print it.
  Future<void> _shareCustomerCard(StampCustomer customer) async {
    // The card prints the branch the customer actually orders from.
    var branch = '';
    try {
      branch = await _service.customerBranch(customer.userId);
    } catch (_) {
      branch = '';
    }
    if (!mounted) return;
    final cardBranch = branch.contains('حيدر') ? 'حيدر' : 'خسرو';

    final cardKey = GlobalKey();
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (_) => Positioned.fill(
        child: IgnorePointer(
          child: Opacity(
            opacity: 0.02,
            child: Material(
              color: Colors.white,
              child: Center(
                child: SizedBox(
                  width: 360,
                  child: RepaintBoundary(
                    key: cardKey,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BmpClubCard(
                            tier: customer.tier,
                            cardNumber: customer.cardNumber,
                            fullName: customer.fullName,
                            branch: cardBranch,
                          ),
                          const SizedBox(height: 12),
                          BmpClubCardBack(cardNumber: customer.cardNumber),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final boundary =
          cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('مش قادر أرسم الكارت');
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw Exception('مش قادر أرسم الكارت');
      final bytes = data.buffer.asUint8List();

      final dir = await getTemporaryDirectory();
      final name =
          customer.cardNumber.isEmpty ? 'BMP-card' : customer.cardNumber;
      final png = File('${dir.path}/$name.png');
      await png.writeAsBytes(bytes);

      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a6,
          margin: const pw.EdgeInsets.all(12),
          build: (context) => pw.Center(
            child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.contain),
          ),
        ),
      );
      final pdf = File('${dir.path}/$name.pdf');
      await pdf.writeAsBytes(await doc.save());

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(png.path), XFile(pdf.path)],
          text: 'كارت عضوية نادي BMP - ${customer.fullName}',
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر مشاركة الكارت: $error')),
      );
    } finally {
      entry.remove();
    }
  }

  @override
  Widget build(BuildContext context) {
    final found = results;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'إصدار كارت',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Color(0xFF10213D),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'دوّر على العميل بالموبايل أو الاسم واختار الفئة. كارت واحد لكل عميل.',
            style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.5),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: const InputDecoration(
                    labelText: 'الموبايل أو الاسم',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: searching || issuing ? null : _search,
                child: const Text('بحث'),
              ),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(
              error!,
              style: const TextStyle(color: Color(0xFF9E3B3B), height: 1.5),
            ),
          ],
          if (found != null && found.isEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'مفيش عميل بالاسم أو الرقم ده.',
              style: TextStyle(color: Colors.black54),
            ),
          ],
          if (found != null)
            for (final customer in found)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.person_outline,
                  color: Color(0xFF9A793B),
                ),
                title: Text(
                  customer.fullName.isEmpty ? 'عميل' : customer.fullName,
                ),
                subtitle: Text(
                  customer.hasCard
                      ? '${customer.phone} • عنده كارت '
                          '${customer.tier} ${customer.cardNumber}'
                      : customer.phone,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (customer.hasCard)
                      IconButton(
                        tooltip: 'مشاركة الكارت',
                        icon: const Icon(Icons.share_outlined, size: 20),
                        onPressed: issuing
                            ? null
                            : () => _shareCustomerCard(customer),
                      ),
                    customer.hasCard
                        ? const Icon(Icons.verified_outlined, size: 18)
                        : const Icon(Icons.add_circle_outline),
                  ],
                ),
                onTap: issuing ? null : () => _pickTier(customer),
              ),
        ],
      ),
    );
  }
}

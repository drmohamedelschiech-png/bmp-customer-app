import 'package:flutter/material.dart';
import '../models/customer_address.dart';
import '../state/address_state.dart';

class AddressesScreen extends StatefulWidget {
  const AddressesScreen({super.key, required this.state});
  final AddressState state;

  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  @override
  void initState() {
    super.initState();
    widget.state.loadRemote();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return Scaffold(
      appBar: AppBar(
        title: const Text('عناويني'),
        actions: [
          IconButton(
            onPressed: state.loadRemote,
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث العناوين',
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: state,
        builder: (_, __) {
          if (state.loading && state.addresses.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.addresses.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('لم تضف أي عنوان بعد'),
                    if (!state.syncedWithServer) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'تعذر تحميل عناوينك من الخادم. اللي بتضيفه هنا '
                        'محفوظ على الجهاز لحد ما الاتصال يرجع.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: state.loadRemote,
                        child: const Text('حاول تاني'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }
          return RadioGroup<String>(
            groupValue: state.selectedId,
            onChanged: (value) {
              if (value != null) state.select(value);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (!state.syncedWithServer)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF6E5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'العناوين محفوظة محليًا حاليًا. بعد تسجيل الدخول وتفعيل جدول العناوين ستتم مزامنتها تلقائيًا.',
                      style: TextStyle(fontSize: 11, color: Colors.black87),
                    ),
                  ),
                for (final address in state.addresses)
                  Card(
                    child: RadioListTile<String>(
                      value: address.id,
                      title: Text(
                        '${address.label} — ${address.recipient}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('${address.fullAddress}\n${address.phone}'),
                      isThreeLine: true,
                      secondary: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final removed =
                              await state.removeAndPersist(address.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                removed
                                    ? 'اتمسح العنوان.'
                                    : 'اتمسح من الجهاز، والخادم رفض الحذف، '
                                        'فهيرجع تاني بعد التحديث.',
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addAddress(context),
        backgroundColor: const Color(0xFF10213D),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إضافة عنوان'),
      ),
    );
  }

  void _addAddress(BuildContext context) {
    final label = TextEditingController(text: 'المنزل');
    final recipient = TextEditingController();
    final phone = TextEditingController();
    final area = TextEditingController();
    final street = TextEditingController();
    final building = TextEditingController();
    final floor = TextEditingController();
    final apartment = TextEditingController();
    final notes = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          18,
          18,
          MediaQuery.of(sheetContext).viewInsets.bottom + 18,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'إضافة عنوان جديد',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _field(label, 'نوع العنوان (المنزل / العمل)'),
              _field(recipient, 'اسم المستلم'),
              _field(phone, 'رقم الهاتف', keyboard: TextInputType.phone),
              _field(area, 'المنطقة / الحي'),
              _field(street, 'اسم الشارع'),
              Row(
                children: [
                  Expanded(child: _field(building, 'رقم العمارة')),
                  const SizedBox(width: 8),
                  Expanded(child: _field(floor, 'الدور')),
                  const SizedBox(width: 8),
                  Expanded(child: _field(apartment, 'الشقة')),
                ],
              ),
              _field(notes, 'علامة مميزة أو تعليمات (اختياري)'),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if ([recipient, phone, area, street]
                        .any((c) => c.text.trim().isEmpty)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'أكمل اسم المستلم والهاتف والمنطقة والشارع.',
                          ),
                        ),
                      );
                      return;
                    }
                    final address = CustomerAddress(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      label: label.text.trim().isEmpty
                          ? 'عنوان'
                          : label.text.trim(),
                      recipient: recipient.text.trim(),
                      phone: phone.text.trim(),
                      area: area.text.trim(),
                      street: street.text.trim(),
                      building: building.text.trim(),
                      floor: floor.text.trim(),
                      apartment: apartment.text.trim(),
                      notes: notes.text.trim(),
                    );
                    final saved = await widget.state.addAndPersist(address);
                    if (sheetContext.mounted) {
                      Navigator.pop(sheetContext);
                    }
                    if (!saved && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'اتحفظ العنوان على الجهاز بس. هيتزامن مع حسابك أول ما يتفعّل جدول العناوين.',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('حفظ العنوان'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    TextInputType keyboard = TextInputType.text,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: TextField(
          controller: c,
          keyboardType: keyboard,
          decoration: InputDecoration(labelText: label),
        ),
      );
}

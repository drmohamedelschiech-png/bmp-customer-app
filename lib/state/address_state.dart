import 'package:flutter/foundation.dart';
import '../models/customer_address.dart';

class AddressState extends ChangeNotifier {
  final List<CustomerAddress> _addresses = [];
  String? selectedId;
  List<CustomerAddress> get addresses => List.unmodifiable(_addresses);
  CustomerAddress? get selected {
    for (final address in _addresses) {
      if (address.id == selectedId) return address;
    }
    return null;
  }

  void add(CustomerAddress address) {
    _addresses.add(address);
    selectedId ??= address.id;
    notifyListeners();
  }
  void select(String id) { selectedId = id; notifyListeners(); }
  void remove(String id) {
    _addresses.removeWhere((a) => a.id == id);
    if (selectedId == id) selectedId = _addresses.isEmpty ? null : _addresses.first.id;
    notifyListeners();
  }
}

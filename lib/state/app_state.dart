import 'package:flutter/foundation.dart';

class AppState extends ChangeNotifier {
  String selectedBranch = 'خسرو';
  String selectedCategory = 'الكل';
  String fulfillment = 'توصيل للمنزل';
  String payment = 'نقدي عند الاستلام';

  static const Map<String, String> fallbackBranchIds = {
    'حيدر': 'a69061cf-d605-4a61-8889-2fdd06e1587e',
    'خسرو': 'a81d9398-b82c-46b4-ba48-feebc0865e16',
  };

  String get selectedBranchId =>
      fallbackBranchIds[selectedBranch] ?? fallbackBranchIds['خسرو']!;

  void setBranch(String value) {
    selectedBranch = value;
    notifyListeners();
  }

  void setCategory(String value) {
    selectedCategory = value;
    notifyListeners();
  }

  void setFulfillment(String value) {
    fulfillment = value;
    notifyListeners();
  }

  void setPayment(String value) {
    payment = value;
    notifyListeners();
  }
}

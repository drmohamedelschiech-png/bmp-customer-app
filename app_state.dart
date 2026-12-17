import 'package:flutter/foundation.dart';

class AppState extends ChangeNotifier {
  String selectedBranch = 'خسرو';
  String fulfillment = 'توصيل للمنزل';
  String payment = 'نقدي عند الاستلام';

  void setBranch(String value) { selectedBranch = value; notifyListeners(); }
  void setFulfillment(String value) { fulfillment = value; notifyListeners(); }
  void setPayment(String value) { payment = value; notifyListeners(); }
}

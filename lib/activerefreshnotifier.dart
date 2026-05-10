import 'package:flutter/material.dart';

class OrderRefreshNotifier extends ChangeNotifier {
  void refresh() {
    notifyListeners();
  }
}

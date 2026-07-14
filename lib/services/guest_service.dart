import 'package:flutter/foundation.dart';

class GuestService extends ChangeNotifier {
  bool _isGuest = false;

  bool get isGuest => _isGuest;

  void enterAsGuest() {
    _isGuest = true;
    notifyListeners();
  }

  void exitGuest() {
    _isGuest = false;
    notifyListeners();
  }
}

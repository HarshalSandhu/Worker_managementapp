import 'package:flutter/material.dart';

class LocaleProvider extends ChangeNotifier {
  Locale _locale = const Locale('en');
  bool _isChanging = false;

  Locale get locale => _locale;
  bool get isChanging => _isChanging;

  Future<void> setLocale(Locale locale) async {
    if (_isChanging) return;

    _isChanging = true;
    notifyListeners();

    _locale = locale;

    await Future.delayed(const Duration(milliseconds: 500));

    _isChanging = false;
    notifyListeners();
  }

  bool get isHindi => _locale.languageCode == 'hi';
  bool get isEnglish => _locale.languageCode == 'en';
}

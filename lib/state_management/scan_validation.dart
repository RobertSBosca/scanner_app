import 'package:shared_preferences/shared_preferences.dart';

class ScanValidation {
  ScanValidation(this._preferences) {
    _pattern = _preferences?.getString(_key) ?? '';
    try {
      _regex = _compile(_pattern);
    } on FormatException {
      // Keep an invalid stored pattern visible so it can be corrected.
      _regex = null;
    }
  }

  static const _key = 'scanRegex';
  final SharedPreferences? _preferences;
  late String _pattern;
  RegExp? _regex;

  String get pattern => _pattern;

  bool accepts(String value) {
    if (_pattern.isEmpty) return true;
    return _regex?.matchAsPrefix(value)?.end == value.length;
  }

  Future<bool> save(String pattern) async {
    final regex = _compile(pattern);
    final preferences = _preferences;
    if (preferences != null && !await preferences.setString(_key, pattern)) {
      return false;
    }
    _pattern = pattern;
    _regex = regex;
    return true;
  }

  static RegExp? _compile(String pattern) {
    if (pattern.isEmpty) return null;
    // Validate the original expression so unmatched groups cannot escape the
    // group that makes alternatives match the entire scan.
    RegExp(pattern);
    return RegExp('^(?:$pattern)\$');
  }
}

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight auth check used by guest UX (menu/cart/checkout).
class AuthSession {
  AuthSession._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const _signedOutKey = 'signed_out';

  static Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: 'auth_token');
    return token != null && token.isNotEmpty;
  }

  /// The customer signed out themselves → next launch opens the sign-in
  /// screen instead of the menu as a guest. Cleared on sign-in or when they
  /// choose "Continue as guest".
  static Future<void> setSignedOut(bool value) async {
    try {
      final p = await SharedPreferences.getInstance();
      if (value) {
        await p.setBool(_signedOutKey, true);
      } else {
        await p.remove(_signedOutKey);
      }
    } catch (_) {}
  }

  static Future<bool> wasSignedOut() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_signedOutKey) ?? false;
    } catch (_) {
      return false;
    }
  }
}

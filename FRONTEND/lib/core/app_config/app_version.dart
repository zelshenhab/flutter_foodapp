import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// This build's version — keep in step with `version:` in pubspec.yaml
/// (a test checks it).
const kAppVersion = '1.2.1';

/// True when [current] is older than [minimum] ("1.2" < "1.2.1" < "1.10").
/// An empty or unreadable [minimum] never blocks anyone.
bool isVersionBelow(String current, String minimum) {
  List<int>? parse(String v) {
    final parts = v.trim().split('.');
    if (v.trim().isEmpty || parts.length > 3) return null;
    final out = <int>[];
    for (final p in parts) {
      final n = int.tryParse(p);
      if (n == null || n < 0) return null;
      out.add(n);
    }
    while (out.length < 3) {
      out.add(0);
    }
    return out;
  }

  final c = parse(current);
  final m = parse(minimum);
  if (c == null || m == null) return false;
  for (var i = 0; i < 3; i++) {
    if (c[i] != m[i]) return c[i] < m[i];
  }
  return false;
}

/// Where the "Update" button goes.
Uri storeUri() {
  if (!kIsWeb && Platform.isIOS) {
    return Uri.parse('itms-apps://apps.apple.com/');
  }
  return Uri.parse(
    'https://play.google.com/store/apps/details?id=com.adamandeve.foodapp',
  );
}

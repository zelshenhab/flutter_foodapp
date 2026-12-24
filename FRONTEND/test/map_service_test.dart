import 'package:flutter/foundation.dart';
import 'package:flutter_foodapp/core/services/map_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const query = 'فرع 1 & 2 + Москва';
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('iOS passes the complete branch address to Apple Maps', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final uri = mapQueryUri(query);
    expect(uri.host, 'maps.apple.com');
    expect(uri.queryParameters['q'], query);
  });

  test('Android preserves special characters in the geo query', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final uri = mapQueryUri(query);
    expect(uri.scheme, 'geo');
    expect(uri.queryParameters['q'], query);
  });

  test('desktop uses a Google Maps search', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final uri = mapQueryUri(query);
    expect(uri.host, 'www.google.com');
    expect(uri.queryParameters['query'], query);
  });
}

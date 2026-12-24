import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

Uri mapQueryUri(String query) {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    return Uri.https('maps.apple.com', '/', {'q': query});
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return Uri.parse('geo:0,0?q=${Uri.encodeComponent(query)}');
  }
  return Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': query,
  });
}

Future<bool> openMapQuery(String query) async {
  final uri = mapQueryUri(query);
  for (final mode in [
    LaunchMode.externalNonBrowserApplication,
    LaunchMode.externalApplication,
  ]) {
    if (await supportsLaunchMode(mode) && await launchUrl(uri, mode: mode)) {
      return true;
    }
  }
  return launchUrl(uri);
}

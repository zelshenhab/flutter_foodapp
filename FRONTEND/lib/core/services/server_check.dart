import 'dart:async';
import 'dart:io';

import '../api_client.dart';

/// Start-up check: can this phone reach *our* API server (the one the app
/// actually uses)? Any HTTP answer counts — only "no answer" (no internet,
/// or the server blocked on this network) means no.
class ServerCheck {
  ServerCheck._();

  static Future<bool> canReachApi({
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final req = await client
          .getUrl(Uri.parse('${Env.apiBaseUrl}/app/config'))
          .timeout(timeout);
      final res = await req.close().timeout(timeout);
      await res.drain<void>();
      return true;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }
}

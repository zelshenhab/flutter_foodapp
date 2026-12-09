class RequestOtpResult {
  final String requestId;
  final int ttl;
  final String? devCode;
  RequestOtpResult({required this.requestId, required this.ttl, this.devCode});
}

class VerifyOtpResult {
  final String accessToken;
  final String refreshToken;
  final Map<String, dynamic> user;

  /// Lets this phone log back in to the same account without an OTP.
  /// Null when the server doesn't support trusted devices yet.
  final String? deviceToken;
  VerifyOtpResult({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
    this.deviceToken,
  });
}

abstract class IAuthService {
  Future<RequestOtpResult> requestCode({
    required String email,
    String? name,
  });

  Future<VerifyOtpResult> verifyCode({
    required String email,
    required String requestId,
    required String code,
  });

  /// Logs in without an OTP using the token this device got on its first
  /// OTP login. Throws (401) if the device is no longer trusted.
  Future<VerifyOtpResult> deviceLogin({
    required String email,
    required String deviceToken,
  });
}


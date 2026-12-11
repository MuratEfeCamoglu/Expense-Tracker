import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Unlocks the app with the device's biometrics or screen lock.
abstract class Authenticator {
  /// Whether the device has biometrics or a PIN/pattern/password set up.
  Future<bool> isAvailable();

  /// True once the user has proven who they are.
  Future<bool> authenticate();
}

class DeviceAuthenticator implements Authenticator {
  final _auth = LocalAuthentication();

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> authenticate() async {
    try {
      // Falls back to the device PIN, pattern or password.
      return await _auth.authenticate(
        localizedReason: 'Kayıtlarını görmek için kilidi aç',
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

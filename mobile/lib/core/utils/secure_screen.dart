import 'package:flutter/services.dart';

class SecureScreen {
  SecureScreen._();

  static const _channel = MethodChannel('app/secure');

  static Future<void> enable() async {
    try {
      await _channel.invokeMethod('enable');
    } on PlatformException {
      // Fail closed is handled by the viewer: see secure_viewer_screen.
      rethrow;
    }
  }

  static Future<void> disable() async {
    try {
      await _channel.invokeMethod('disable');
    } on PlatformException {
      // Nothing to do.
    }
  }
}
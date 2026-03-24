import 'package:flutter/services.dart';

/// Controls device ringer mode on Android via a MethodChannel.
/// On iOS it only shows a notification (OS restriction).
class RingerService {
  static final RingerService _instance = RingerService._internal();
  factory RingerService() => _instance;
  RingerService._internal();

  static const _channel = MethodChannel('com.mosquesilence/ringer');

  /// Returns true if DND permission is granted (Android only).
  Future<bool> hasDndPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasDndPermission') ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens the DND permission settings page.
  Future<void> requestDndPermission() async {
    try {
      await _channel.invokeMethod('requestDndPermission');
    } on PlatformException {
      // ignore
    }
  }

  /// Saves the current ringer mode then sets phone to silent.
  Future<void> silencePhone() async {
    try {
      await _channel.invokeMethod('silencePhone');
    } on PlatformException {
      // ignore
    }
  }

  /// Restores the ringer mode that was saved before silencing.
  Future<void> restoreRinger() async {
    try {
      await _channel.invokeMethod('restoreRinger');
    } on PlatformException {
      // ignore
    }
  }

  /// Returns current ringer mode: 'silent' | 'vibrate' | 'normal'
  Future<String> getRingerMode() async {
    try {
      return await _channel.invokeMethod<String>('getRingerMode') ?? 'normal';
    } on PlatformException {
      return 'normal';
    }
  }
}

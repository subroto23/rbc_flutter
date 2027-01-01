import 'dart:io';

import 'package:flutter/services.dart';

/// ফোনের Downloads ফোল্ডারে ফাইল রাখা ও খোলা (MainActivity.kt)।
class DeviceFiles {
  DeviceFiles._();

  static const _channel = MethodChannel('rbc/files');

  /// রাখা ফাইলের ঠিকানা। Android 10-এর আগের ফোনে null: তখন শেয়ারের তালিকা থেকে রাখতে হয়।
  static Future<String?> saveToDownloads(File file, String name, String mime) =>
      _channel.invokeMethod<String>('save', {'path': file.path, 'name': name, 'mime': mime});

  static Future<bool> open(String uri, String mime) async =>
      await _channel.invokeMethod<bool>('open', {'uri': uri, 'mime': mime}) ?? false;
}

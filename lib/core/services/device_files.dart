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

  /// ফোনের প্রিন্টের পাতা খোলে। মাপ মিলিমিটারে; [height] ০ হলে লম্বা রোল কাগজ।
  static Future<void> printPdf(File file, String name, double width, double height) =>
      _channel.invokeMethod<void>('print', {'path': file.path, 'name': name, 'width': width, 'height': height});
}

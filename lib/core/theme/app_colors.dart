import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';

/// অ্যাপের আগের পাতাগুলোর রং। লাইট/ডার্ক ঠিক হয় এক জায়গা থেকেই: [C.theme]।
class RbcColors {
  RbcColors._();

  static const _navy = Color(0xFF102A43), _cream = Color(0xFFF7F3EA);

  static const Color accent = Color(0xFFF4B400);

  /// হলুদের উপরের লেখা; দুই মোডেই গাঢ়
  static const Color onAccent = _navy;

  /// লেখা ও আইকন
  static Color get primary => dl(_navy, C.ink);

  /// লেখার ঘরের জমিন
  static Color get surface => dl(_cream, C.surface2);

  /// কার্ড, শিট ও মেনু
  static Color get card => dl(_cream, C.surface);

  /// আগে যেখানে সাদা কার্ড ছিল
  static Color get sheet => dl(Colors.white, C.surface);

  /// আগে যেখানে হালকা ধূসর জমিন ছিল
  static Color get page => dl(const Color(0xFFF5F7FA), C.surface2);

  /// গাঢ় পট: উপরের ও নিচের বার, বোতাম, গাঢ় কার্ড। দুই মোডেই গাঢ়, তার উপরে [onDeep]।
  static Color get deep => dl(_navy, const Color(0xFF26234A));
  /// কাজের বোতাম; ডার্কে গাঢ় কার্ডের উপর যেন আলাদা বোঝা যায়
  static Color get button => dl(_navy, C.solid);
  static const Color onDeep = _cream;
}

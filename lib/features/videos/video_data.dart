import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/ui/format.dart';

/// ক্লাবের ভিডিও; নতুন ভিডিও যোগ করতে এখানে একটি অংশ বাড়ান।
class Video {
  const Video({required this.slug, required this.title, required this.short, required this.text, required this.src, required this.poster, required this.seconds, required this.color, required this.chapters, this.more = const []});

  final String slug, title, short, text, src, poster;
  final int seconds;
  final Color color;

  /// (সেকেন্ড, নাম)
  final List<(int, String)> chapters;

  /// (ঠিকানা, বোতামের লেখা)
  final List<(String, String)> more;
}

/// ৪৯৯ → "৮:১৯"
String videoClock(int s) => bnDigits('${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')}');

const videos = [
  Video(
    slug: 'system-tour',
    title: 'সবার চোখের সামনে পূজার হিসাব: নতুন তহবিল ব্যবস্থা',
    short: 'নতুন তহবিল ব্যবস্থা',
    text: 'প্রণামী জমা থেকে পূজা শেষের রিপোর্ট পর্যন্ত: কার হাতে কত টাকা, কোন দোকানে কত বাকি, কোন খাতে কত খরচ, সব কীভাবে গ্রামের যে কেউ ফোনেই দেখতে পারবেন। বাড়তি টাকা থাকে ব্যাংকে, চারজনের যৌথ নামে।',
    src: '/videos/system-tour.mp4',
    poster: '/videos/system-tour.jpg',
    seconds: 499,
    color: Color(0xFF13955F),
    more: [('/system', 'স্লাইডগুলো নিজে দেখুন')],
    chapters: [
      (0, 'শুরু'),
      (24, 'আগে যেভাবে চলত'),
      (67, 'কীভাবে কাজ করে'),
      (172, 'কার হাতে কত টাকা'),
      (249, 'স্বচ্ছতা ও নিরাপত্তা'),
      (322, 'পূজা শেষের রিপোর্ট'),
      (353, 'আপনার জন্য কী বদলাবে'),
      (424, 'বাড়তি টাকা থাকে ব্যাংকে'),
      (462, 'ধন্যবাদ'),
      (490, 'বিশেষ কৃতজ্ঞতা'),
    ],
  ),
  Video(
    slug: 'dinkhon-panjika',
    title: 'দিনক্ষণ: সম্পূর্ণ বাংলা পঞ্জিকা, একদম বিনামূল্যে',
    short: 'দিনক্ষণ পঞ্জিকা',
    text: 'তিথি, নক্ষত্র, পূজা-পার্বণ, একাদশী ও পারণ, বিয়ের শুভ দিন, রাশিফল, গ্রহণ: পুরো বাংলা পঞ্জিকা মোবাইল আর কম্পিউটারে, আপনার শহরের সময়ে।',
    src: '/videos/dinkhon-panjika.mp4',
    poster: '/videos/dinkhon-panjika.jpg',
    seconds: 321,
    color: Color(0xFFD9480F),
    more: [('/panjika', 'পঞ্জিকা খুলুন')],
    chapters: [
      (1, 'শুরু'),
      (13, 'দিনক্ষণ'),
      (28, 'পুরো মাসের বাংলা ক্যালেন্ডার'),
      (44, 'এক ক্লিকে দিনের পুরো পঞ্জিকা'),
      (60, 'মোবাইলে আরও সহজ'),
      (70, 'পঞ্চাঙ্গ'),
      (84, 'পূজা ও পার্বণ'),
      (100, 'একাদশী ও পারণ'),
      (115, 'পূর্ণিমা ও অমাবস্যা'),
      (127, 'ব্রত ও শ্রাদ্ধ'),
      (142, 'বিয়ে ও শুভ অনুষ্ঠানের দিন'),
      (157, 'শুভ কর্ম'),
      (166, 'যোটক বিচার'),
      (176, 'আজকের রাশিফল'),
      (185, 'সূর্যগ্রহণ ও চন্দ্রগ্রহণ'),
      (194, 'বাংলা মাস ও দিবস'),
      (205, 'তারিখ রূপান্তর ও জন্ম নক্ষত্র'),
      (218, 'যেকোনো দিন খুঁজুন'),
      (230, 'প্যাডে ডাউনলোড ও প্রিন্ট'),
      (245, 'আপনার শহরের সময়ে'),
      (260, 'প্রচলিত পঞ্জিকার মতোই নির্ভুল'),
      (274, 'অ্যাপের মতো, একদম ফ্রি'),
      (287, 'শেষ কথা'),
      (312, 'বিশেষ কৃতজ্ঞতা'),
    ],
  ),
];

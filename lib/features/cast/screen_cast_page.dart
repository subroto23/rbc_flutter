import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/shell/app_menu.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/shared/widgets/pro_card.dart';
import 'package:url_launcher/url_launcher.dart';

/// পুরো চলন্ত অ্যাপ টিভিতে দেখানোর পাতা
class ScreenCastPage extends StatelessWidget {
  const ScreenCastPage({super.key});

  static const _steps = [
    'টিভি চালু করুন। ফোন ও টিভি একই ওয়াই-ফাইতে রাখুন।',
    'উপরের বোতাম চেপে তালিকা থেকে আপনার টিভির নাম বাছুন।',
    'টিভিতে ফোনের পর্দা এলে অ্যাপে ফিরে যেকোনো পাতা খুলুন। ফোন আড়াআড়ি ধরলে টিভিতে বড় দেখাবে।',
  ];

  Future<void> _pick(BuildContext context) async {
    final bar = ScaffoldMessenger.of(context);
    if (!await ScreenCast.instance.open()) {
      bar.showSnackBar(const SnackBar(content: Text('এই ফোনে টিভি বাছার পাতা পাওয়া যায়নি। নিচের "টিভি তালিকায় নেই?" অংশটি দেখুন।')));
    }
  }

  Future<void> _homeApp(BuildContext context) async {
    final bar = ScaffoldMessenger.of(context);
    if (await ScreenCast.instance.openHomeApp()) return;
    try {
      if (await launchUrl(Uri.parse('https://play.google.com/store/apps/details?id=com.google.android.apps.chromecast.app'), mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    bar.showSnackBar(const SnackBar(content: Text('প্লে স্টোর খোলা গেল না। সেখানে "Google Home" খুঁজে নিন।')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('অ্যাপ টিভিতে দেখান'), actions: const [MenuButton()]),
      body: ListenableBuilder(
        listenable: ScreenCast.instance,
        builder: (context, _) {
          final cast = ScreenCast.instance;
          return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 40), children: [
            ProCard(
              highlight: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Icon(cast.active ? Icons.cast_connected_rounded : Icons.cast_rounded, color: RbcColors.accent, size: 46),
                const SizedBox(height: 10),
                _text(
                    cast.detected
                        ? 'পর্দা টিভিতে দেখা যাচ্ছে'
                        : cast.active
                            ? 'টিভি বাছা হয়ে গেলে অ্যাপ চালাতে থাকুন'
                            : 'ফোনে যা চলবে, টিভিতেও তা-ই দেখা যাবে',
                    size: 19,
                    bold: true,
                    light: true,
                    center: true),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => _pick(context),
                  style: FilledButton.styleFrom(backgroundColor: RbcColors.accent, foregroundColor: RbcColors.onAccent),
                  icon: const Icon(Icons.tv_rounded),
                  label: Text(cast.detected ? 'টিভি বদলান বা বন্ধ করুন' : 'টিভি বেছে নিন'),
                ),
                if (cast.active && !cast.detected)
                  TextButton(
                    onPressed: cast.stop,
                    child: const Text('টিভিতে দেখানো শেষ', style: TextStyle(color: RbcColors.onDeep, fontWeight: FontWeight.w800)),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            ProCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final (i, step) in _steps.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      CircleAvatar(radius: 14, backgroundColor: RbcColors.accent, child: Text('১২৩'[i], style: const TextStyle(fontSize: 15, height: 1.5, fontWeight: FontWeight.w900, color: RbcColors.onAccent))),
                      const SizedBox(width: 12),
                      Expanded(child: _text(step)),
                    ]),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            _section(Icons.lock_rounded, 'ঘরের সবাই যা দেখবেন', [
              'টিভিতে ফোনের পুরো পর্দা যায়: অন্য অ্যাপ, মেসেজ ও নোটিফিকেশনও। শুরুর আগে ফোনের "বিরক্ত করবেন না" (Do Not Disturb) চালু করে নিন।',
              'এখান থেকে শুরু করলে গ্রামের সদস্যদের তথ্য (NID, ফোন নম্বর) ও ই-মেইল লগইনের পাতা অ্যাপ নিজে ঢেকে রাখে।',
            ]),
            const SizedBox(height: 16),
            _section(Icons.help_rounded, 'টিভি তালিকায় নেই?', [
              'Android TV, Google TV বা Chromecast হলে Google Home অ্যাপ দিয়ে চেষ্টা করুন: টিভির নামে চেপে "Cast my screen"।',
              'Samsung বা LG টিভিতে আগে টিভির "Screen Mirroring" বা "Screen Share" চালু করতে হতে পারে। সব ফোন এসব টিভিতে সরাসরি দেখাতে পারে না।',
              'কোনোটিই না হলে টিভিতে একটি Chromecast বা Android TV বক্স লাগিয়ে নেওয়া যায়।',
            ], action: OutlinedButton(onPressed: () => _homeApp(context), child: const Text('Google Home খুলুন'))),
            const SizedBox(height: 16),
            _section(Icons.settings_remote_rounded, 'টিভির রিমোট আলাদা জিনিস', [
              'সেখানে টিভির ব্রাউজারে ওয়েবসাইটের বাছাই করা পাতা খোলে, আর ফোন শুধু রিমোট। ফোনের পর্দা টিভিতে যায় না।',
            ], action: OutlinedButton(onPressed: () => openLink(context, '/cast'), child: const Text('টিভির রিমোট খুলুন'))),
          ]);
        },
      ),
    );
  }

  Widget _section(IconData icon, String title, List<String> lines, {Widget? action}) => ProCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Icon(icon, color: RbcColors.primary), const SizedBox(width: 10), Expanded(child: _text(title, size: 17, bold: true))]),
          for (final line in lines) Padding(padding: const EdgeInsets.only(top: 10), child: _text(line)),
          if (action != null) Padding(padding: const EdgeInsets.only(top: 14), child: action),
        ]),
      );

  static Widget _text(String s, {double size = 15, bool bold = false, bool light = false, bool center = false}) => Text(s,
      textAlign: center ? TextAlign.center : null,
      style: TextStyle(fontSize: size, height: 1.5, fontWeight: bold ? FontWeight.w900 : FontWeight.w600, color: light ? RbcColors.onDeep : RbcColors.primary));
}

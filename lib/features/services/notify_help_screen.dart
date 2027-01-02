import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:rbc_flutter_professional/features/shell/app_menu.dart';
import 'package:rbc_flutter_professional/core/services/panjika_notify.dart';
import 'package:rbc_flutter_professional/core/services/rbc_notification_service.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/shared/widgets/pro_card.dart';

/// নোটিফিকেশন না এলে বা দেরিতে এলে: কী বন্ধ আছে দেখায়, আর ঠিক জায়গায় নিয়ে যায়।
class NotifyHelpScreen extends StatefulWidget {
  const NotifyHelpScreen({super.key});

  @override
  State<NotifyHelpScreen> createState() => _NotifyHelpScreenState();
}

class _NotifyHelpScreenState extends State<NotifyHelpScreen> with WidgetsBindingObserver {
  final _android = FlutterLocalNotificationsPlugin().resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  bool? _allowed, _exact;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // ফোনের সেটিংস থেকে ফিরলে অবস্থা নতুন করে দেখা
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final allowed = await _android?.areNotificationsEnabled(), exact = await _android?.canScheduleExactNotifications();
    if (!mounted) return;
    final changed = _exact != null && exact != _exact;
    setState(() {
      _allowed = allowed;
      _exact = exact;
    });
    if (changed) await PanjikaNotify.instance.refresh();
  }

  Future<void> _allow() async {
    // একবার "না" বলা থাকলে Android আর জিজ্ঞেস করে না, তখন অ্যাপের সেটিংস খোলে
    if (await _android?.requestNotificationsPermission() != true) await Geolocator.openAppSettings();
    await _check();
  }

  Future<void> _test() async {
    var text = '১ মিনিট পর একটি পরীক্ষার নোটিফিকেশন আসবে। এখন অ্যাপ বন্ধ করে ফোন লক করে দেখুন।';
    try {
      await RbcNotificationService.scheduleTest(const Duration(minutes: 1));
    } catch (e) {
      debugPrint('notify test: $e');
      text = 'পরীক্ষা চালানো যায়নি। আগে উপরের অনুমতিগুলো দিন।';
    }
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 6)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: RbcColors.page,
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.of(context).maybePop()),
          title: const Text('নোটিফিকেশন ঠিক করুন'), actions: const [MenuButton()]),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            _Step(title: '১. নোটিফিকেশনের অনুমতি', text: 'এটি বন্ধ থাকলে কোনো খবরই আসে না।', ok: _allowed, button: 'অনুমতি দিন', onTap: _allow),
            _Step(
              title: '২. ঠিক সময়ে আসা',
              text: 'সকালের পঞ্জিকা ও উৎসবের খবর ঠিক সময়ে আসতে "Alarms & reminders" চালু করুন।',
              ok: _exact,
              button: 'চালু করুন',
              onTap: () async {
                await _android?.requestExactAlarmsPermission();
                await _check();
              },
            ),
            _Step(
              title: '৩. ব্যাটারি সেভার',
              text: 'সেটিংস খুলে Battery-তে "Unrestricted" বা "No restrictions" দিন।\n'
                  '• Xiaomi, Redmi, Poco: Autostart চালু করুন\n'
                  '• Oppo, Realme, Vivo, OnePlus: Auto launch ও Background activity চালু করুন\n'
                  '• Samsung: Sleeping apps তালিকা থেকে RBC সরান',
              button: 'অ্যাপের সেটিংস খুলুন',
              onTap: Geolocator.openAppSettings,
            ),
            _Step(title: '৪. পরীক্ষা করুন', text: 'শুধু এই ফোনে একটি পরীক্ষার খবর আসবে।', button: 'পরীক্ষা করুন', onTap: _test),
          ],
        ),
      );
}

class _Step extends StatelessWidget {
  const _Step({required this.title, required this.text, required this.button, required this.onTap, this.ok});

  final String title, text, button;

  /// true: ঠিক আছে, বোতাম লাগে না। null: ফোন থেকে জানা যায় না।
  final bool? ok;
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ProCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(title, style: TextStyle(color: RbcColors.primary, fontSize: 17, fontWeight: FontWeight.w900))),
                if (ok != null)
                  Icon(ok! ? Icons.check_circle_rounded : Icons.error_rounded, color: ok! ? Colors.green : Colors.red, semanticLabel: ok! ? 'চালু আছে' : 'বন্ধ আছে'),
              ]),
              const SizedBox(height: 6),
              Text(text, style: TextStyle(color: RbcColors.primary.withValues(alpha: .75), height: 1.5)),
              if (ok != true) ...[
                const SizedBox(height: 10),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: RbcColors.button, foregroundColor: Colors.white),
                  onPressed: onTap,
                  child: Text(button),
                ),
              ],
            ],
          ),
        ),
      );
}

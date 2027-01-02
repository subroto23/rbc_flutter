import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/shell/app_menu.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/update/app_update_panel.dart';
import 'package:rbc_flutter_professional/features/update/app_update_service.dart';
import 'package:rbc_flutter_professional/features/update/app_version.dart';

/// মেনু বা সংস্করণের লেখা থেকে খোলে: নতুন সংস্করণ আছে কি না নিজে দেখা, আর নিজে আপডেট বা আবার ইন্সটল করা।
class AppUpdateScreen extends StatefulWidget {
  const AppUpdateScreen({super.key, this.service});

  final AppUpdateService? service;

  @override
  State<AppUpdateScreen> createState() => _AppUpdateScreenState();
}

class _AppUpdateScreenState extends State<AppUpdateScreen> {
  late final AppUpdateService _service = widget.service ?? AppUpdateService();
  late Future<({AppRelease? release, int installed})> _latest = _service.latest();
  bool _otherKey = false;

  void _again() => setState(() {
        _otherKey = false;
        _latest = _service.latest();
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: RbcColors.deep,
        appBar: AppBar(
          title: const Text('অ্যাপ আপডেট'),
          backgroundColor: RbcColors.deep,
          foregroundColor: RbcColors.onDeep,
          elevation: 0, actions: const [MenuButton()]),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FutureBuilder(future: _latest, builder: _body),
                  const SizedBox(height: 24),
                  AppVersionText(color: RbcColors.onDeep.withValues(alpha: .8), prefix: 'ফোনে আছে: ', opensUpdate: false),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _body(BuildContext context, AsyncSnapshot<({AppRelease? release, int installed})> snap) {
    if (snap.connectionState != ConnectionState.done) {
      return const Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: RbcColors.accent));
    }
    if (snap.hasError) return _message('নতুন সংস্করণ আছে কি না দেখা গেল না। ইন্টারনেট দেখে আবার চেষ্টা করুন।');
    final (:release, :installed) = snap.data!;
    if (release == null) return _message('এখনো কোনো সংস্করণ প্রকাশ হয়নি।');
    if (_otherKey) {
      return _message('ফোনে থাকা অ্যাপটি অন্যভাবে বানানো, তাই এর উপর নতুন সংস্করণ বসবে না। মুছে আবার ইন্সটল করার আগে ক্লাবের অ্যাডমিনকে জানান।');
    }
    return AppUpdatePanel(
      key: ValueKey(release.versionCode),
      service: _service,
      release: release,
      current: installed >= release.versionCode,
      onOtherKey: () => setState(() => _otherKey = true),
    );
  }

  Widget _message(String text) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: RbcColors.onDeep, fontSize: 16, height: 1.5)),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: RbcColors.accent,
              foregroundColor: RbcColors.onAccent,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _again,
            child: const Text('আবার দেখুন', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ),
        ],
      );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rbc_flutter_professional/features/update/app_update_screen.dart';
import 'package:rbc_flutter_professional/features/update/app_update_service.dart';

/// ফোনে বসানো অ্যাপের সংস্করণ, যেমন "ভার্সন ২.১৬.০ (৩০১৮)"। জানা না গেলে কিছু দেখায় না।
class AppVersionText extends StatefulWidget {
  const AppVersionText({super.key, required this.color, this.prefix = '', this.opensUpdate = true});

  final Color color;
  final String prefix;

  /// চাপলে আপডেটের পাতা খোলে
  final bool opensUpdate;

  @override
  State<AppVersionText> createState() => _AppVersionTextState();
}

class _AppVersionTextState extends State<AppVersionText> {
  String _text = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final text = await AppUpdateService.installedVersion();
      if (mounted) setState(() => _text = text);
    } on PlatformException catch (e) {
      debugPrint('version: $e');
    } on MissingPluginException {
      // Android ছাড়া অন্য কোথাও এই অংশ নেই
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_text.isEmpty) return const SizedBox.shrink();
    final text = Text(
      '${widget.prefix}$_text',
      textAlign: TextAlign.center,
      style: TextStyle(color: widget.color, fontSize: 13, fontWeight: FontWeight.w700),
    );
    if (!widget.opensUpdate) return text;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AppUpdateScreen())),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14), child: text),
    );
  }
}

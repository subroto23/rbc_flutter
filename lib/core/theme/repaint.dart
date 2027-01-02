import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';

/// লাইট/ডার্ক বদলালে খোলা সব পাতা, মেনু ও বার্তা একসাথে নতুন রঙে আঁকা হয়। MaterialApp-এর builder-এ একবারই বসে।
class ThemeRepaint extends StatefulWidget {
  const ThemeRepaint({super.key, required this.child});

  final Widget child;

  @override
  State<ThemeRepaint> createState() => _ThemeRepaintState();
}

class _ThemeRepaintState extends State<ThemeRepaint> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    C.theme.addListener(_repaint);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    C.theme.removeListener(_repaint);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => C.followPhone();

  void _repaint() {
    if (!mounted) return;
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    mark(context as Element);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        // যে পাতা নিজে ঠিক করে না, সেখানে নিচের বোতামগুলো (Back, Home) গাঢ় পটে সাদা; না হলে আগের পাতার রঙ থেকে যেত
        value: SystemUiOverlayStyle.light.copyWith(systemNavigationBarColor: RbcColors.deep),
        child: widget.child,
      );
}

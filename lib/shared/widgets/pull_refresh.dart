import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';

/// টেনে রিফ্রেশ: রাখা তথ্য ফেলে সার্ভার থেকে নতুন আনে
class PullRefresh extends StatelessWidget {
  const PullRefresh({super.key, required this.onRefresh, required this.child, this.color});

  final Future<void> Function() onRefresh;
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: color,
        onRefresh: () {
          ApiClient.instance.cache.clear();
          return onRefresh();
        },
        child: child,
      );
}

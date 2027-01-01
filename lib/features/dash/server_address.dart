import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/config/server_address.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';

/// সুপার অ্যাডমিন: সার্ভারের ডোমেইন বদলালে সবার অ্যাপকে নতুন ঠিকানায় পাঠানো
class ServerAddressTab extends StatefulWidget {
  const ServerAddressTab({super.key});

  @override
  State<ServerAddressTab> createState() => _ServerAddressTabState();
}

class _ServerAddressTabState extends State<ServerAddressTab> {
  J? _saved;
  String _text = '';
  Object? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _take(J d) {
    _saved = d;
    _text = str(d['address']);
    _error = null;
  }

  Future<void> _load() async {
    try {
      final d = mapOf(await call('GET', '/api/v1/server/address'));
      if (mounted) setState(() => _take(d));
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _save() async {
    final address = _text.trim();
    if (address.isNotEmpty && ServerAddress.clean(address) == null) return notifyError('পুরো ঠিকানা দিন, যেমন https://api.rbcweb.site');
    if (!await confirmAction(
      title: address.isEmpty ? 'ঠিকানাটি মুছবেন?' : 'সবার অ্যাপ নতুন ঠিকানায় যাবে',
      text: address.isEmpty ? 'সবার অ্যাপ এই সার্ভারেই থাকবে।' : address,
      confirmText: address.isEmpty ? 'হ্যাঁ, মুছুন' : 'হ্যাঁ, চালু করুন',
      danger: address.isEmpty,
    )) return;
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final d = mapOf(await call('PUT', '/api/v1/server/address', {'address': address}));
      notifySuccess(address.isEmpty ? 'ঠিকানা মুছে দেওয়া হয়েছে' : 'নতুন ঠিকানা চালু হয়েছে');
      if (mounted) setState(() => _take(d));
      unawaited(ServerAddress.instance.refresh(notBefore: Duration.zero));
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DashBody(onRefresh: _load, children: [
        const Head('সার্ভারের ঠিকানা', sub: 'সার্ভারের ডোমেইন বদলালে নতুনটি এখানে দিন। সবার ফোনের অ্যাপ নিজে থেকে নতুন ঠিকানায় চলবে।'),
        box(
          vs([
            T('আগে নতুন ঠিকানায় সার্ভার চালু করুন, তারপর এখানে দিন।', s: 14, lh: 22),
            T('ঠিকানা দেওয়ার পর অন্তত ২ দিন পুরাতন সার্ভারটিও চালু রাখুন।', s: 14, lh: 22),
          ], gap: 6),
          bg: C.brandA(.05),
          bd: C.brandA(.25),
          r: 16,
          p: pa(16),
          mg: po(b: 16),
        ),
        if (_saved == null)
          _error != null ? loadFailed(_error!, () => unawaited(_load())) : const Loading(rows: 2)
        else
          formCard([
            ValueListenableBuilder(
              valueListenable: ServerAddress.instance.address,
              builder: (_, now, __) => vs([T('এই ফোনের অ্যাপ এখন চলছে', s: 12, c: C.muted), T(now, s: 15, w: 600)], gap: 2),
            ),
            field('নতুন ঠিকানা', Input(value: _text, hint: 'https://api.rbcweb.site', maxLength: 200, onChanged: (v) => _text = v), hint: 'ঠিকানাটি আমাদেরই সার্ভার কি না যাচাই করে তবেই সংরক্ষণ হয়। না বদলালে ফাঁকা রাখুন।'),
            if (truthy(_saved!['address']) && !truthy(_saved!['verified'])) T('এই ঠিকানায় এখন আমাদের সার্ভার পাওয়া যাচ্ছে না, তাই অ্যাপ সেখানে যাচ্ছে না।', s: 14, c: C.danger),
            saveBtn('সংরক্ষণ করুন', _save, busy: _busy),
            if (truthy(_saved!['updatedBy'])) T('শেষ পরিবর্তন: ${_saved!['updatedBy']}', s: 12, c: C.muted),
          ]),
      ]);
}

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/core/services/steady.dart';
import 'package:rbc_flutter_professional/core/services/token_storage.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';

const _channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

/// যে ফোনে গোপন তথ্যের চাবি নষ্ট: সব মুছে না ফেলা পর্যন্ত ([forever] হলে তার পরেও) কিছুই চলে না
Map<String, String> _broken({bool forever = false}) {
  final kept = <String, String>{};
  var bad = true;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async {
    final a = call.arguments as Map;
    if (call.method == 'deleteAll') {
      if (!forever) bad = false;
      kept.clear();
      return null;
    }
    if (bad) throw PlatformException(code: 'BadPaddingException');
    if (call.method == 'read') return kept[a['key']];
    if (call.method == 'write') kept['${a['key']}'] = '${a['value']}';
    if (call.method == 'delete') kept.remove(a['key']);
    return null;
  });
  return kept;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final me = AppUser(email: 'a@b.c', name: 'ক', photo: '', token: 'x', role: 'user');

  test('ফোনের মেমোরি পড়া', () {
    expect(Steady.parseMemory('MemTotal:        1533412 kB\nMemFree: 1 kB'), 1497);
    expect(Steady.parseMemory('অন্য কিছু'), null);
  });

  test('শুধু বড় ছবিই ছোট মাপে খোলে, অনুপাত ঠিক থাকে', () {
    expect(Steady.fit(Steady.maxSide, 10), null);
    final half = Steady.fit(Steady.maxSide * 2, Steady.maxSide)!;
    expect([half.width, half.height], [Steady.maxSide, Steady.maxSide ~/ 2]);
    expect(Steady.fit(Steady.maxSide * 10, 1)!.height, 1);
  });

  test('চাবি নষ্ট হলেও অ্যাপ খোলে, আর নতুন লগইন থাকে', () async {
    final kept = _broken();
    final tokens = TokenStorage();
    expect(await tokens.readUser(), null);
    await tokens.saveUser(me);
    expect(kept.values.single, contains('a@b.c'));
    expect((await tokens.readUser())?.email, 'a@b.c');
  });

  test('কিছুতেই রাখা না গেলেও ভুল ছড়ায় না', () async {
    _broken(forever: true);
    final tokens = TokenStorage();
    await tokens.saveUser(me);
    expect(await tokens.readUser(), null);
    await tokens.clear();
  });
}

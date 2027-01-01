import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/features/dash/activity.dart';
import 'package:rbc_flutter_professional/features/dash/dash_page.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/dash/members.dart';
import 'package:rbc_flutter_professional/features/dash/villagers.dart';
import 'package:rbc_flutter_professional/ui/html_editor.dart';

void main() {
  final earns = <String, dynamic>{'key': 'earns', 'label': 'আয়', 'group': 'হিসাব', 'actions': ['read', 'create', 'delete']};

  test('সুপার অ্যাডমিনের বিভাগগুলো নেটিভ, অন্য রোল দেখতে পায় না', () {
    for (final href in ['/dashboard/members', '/dashboard/activity', '/dashboard/settings']) {
      final hub = hubs.firstWhere((h) => h.href == href);
      expect(nativeHub(hub), isTrue, reason: href);
      expect(hub.open(Me({'role': 'admin'})), isTrue);
      for (final r in ['moderator', 'rbc', 'villagers', 'user', '']) {
        expect(hub.open(Me({'role': r})), isFalse, reason: '$href $r');
      }
    }
    // বাড়তি অনুমতিতে শুধু সেই ট্যাবটিই খোলে; ব্যবহারকারী ও রোল কাউকে দেওয়া যায় না
    final me = Me({'role': 'rbc', 'effectivePermissions': ['villagers:read']});
    expect([for (final t in hubs.firstWhere((h) => h.href == '/dashboard/members').tabsFor(me)) t.key], ['villagers']);
  });

  test('অনুমতি: যোগ দিলে দেখা আসে, দেখা সরালে সব যায়, রোলের অনুমতি আলাদা করে জমা হয় না', () {
    expect(togglePermission([], earns, 'create', on: true).toSet(), {'earns:create', 'earns:read'});
    expect(togglePermission(['earns:read', 'earns:create', 'x:read'], earns, 'read', on: false), ['x:read']);
    expect(togglePermission([], earns, 'create', on: true, locked: ['earns:read']), ['earns:create']);
    expect(describePermissions([earns], ['earns:read', 'earns:create']), [('আয়', 'দেখা · যোগ')]);
    expect(describePermissions([earns], ['earns:read', 'earns:create', 'earns:delete']), [('আয়', 'সব')]);
  });

  test('গ্রামবাসী: খোঁজা, সাজানো ও যোগ করার দিন', () {
    final list = <J>[
      {'_id': '6b37c8623d4b19ac3aed2e14', 'name': 'নরেন', 'gender': 'male', 'bloodGroup': 'B+'},
      {'_id': '6a0000003d4b19ac3aed2e14', 'name': 'কমলা', 'gender': 'Female'},
    ];
    expect(addedDay('6b37c8623d4b19ac3aed2e14'), '2027-01-01');
    expect(addedDay('x'), '');
    expect([for (final p in sortPeople(list, Paging(sort: 'name', order: 'asc'))) p['name']], ['কমলা', 'নরেন']);
    expect(sortPeople(list, Paging(sort: 'name')..q = 'b+').single['name'], 'নরেন');
    expect(sortPeople(list, Paging(sort: 'created'), from: '2027-01-01').single['name'], 'নরেন');
    expect(genderOf(list.first), 'Male');
  });

  test('ইতিহাসে রোল ও অনুমতির বদল সহজ ভাষায়', () {
    final names = ActivityNames([earns], {'r1': 'ম্যানেজার'});
    final e = <String, dynamic>{
      'path': '/api/auth/user/update/1', 'action': 'এডিট', 'target': {'name': 'সজল'}, //
      'before': {'role': 'user', 'extraRoles': [], 'permissions': []},
      'after': {'role': 'rbc', 'extraRoles': ['r1'], 'permissions': ['earns:read']},
    };
    expect(names.summary(e), 'সজল: মূল রোল ক্লাব সদস্য · + ম্যানেজার · + আয় (দেখা)');
    expect(names.summary({'note': 'নতুন আয়', 'path': '/api/v1/earns'}), 'নতুন আয়');
  });

  test('খালি লেখা চেনা', () {
    expect(emptyHtml('<p><br></p>&nbsp;'), isTrue);
    expect(emptyHtml('<p>ক</p>'), isFalse);
    expect(emptyHtml('<p><img src="https://a/b.jpg"></p>'), isFalse);
  });
}

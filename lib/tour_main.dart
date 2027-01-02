import 'dart:ui' show PlatformDispatcher;import 'dart:async';import 'dart:convert';import 'dart:io';
import 'package:flutter/material.dart';import 'package:flutter/services.dart';import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';import 'package:timezone/data/latest.dart' as tz;
import 'package:rbc_flutter_professional/firebase_options.dart';
import 'package:rbc_flutter_professional/core/theme/app_theme.dart';
import 'package:rbc_flutter_professional/core/services/api_cache.dart';import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/steady.dart';import 'package:rbc_flutter_professional/core/services/panjika_notify.dart';
import 'package:rbc_flutter_professional/core/services/calendar_service.dart';
import 'package:rbc_flutter_professional/core/services/rbc_firebase_notification_service.dart';import 'package:rbc_flutter_professional/core/services/rbc_notification_service.dart';
import 'package:rbc_flutter_professional/core/services/token_storage.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';import 'package:rbc_flutter_professional/features/auth/identity.dart';import 'package:rbc_flutter_professional/features/auth/user_model.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';import 'package:rbc_flutter_professional/features/shell/app_shell.dart';
import 'package:rbc_flutter_professional/features/posts/add_post_screen.dart';import 'package:rbc_flutter_professional/features/posts/posts_screen.dart';
import 'package:rbc_flutter_professional/features/profile/profile_screen.dart';import 'package:rbc_flutter_professional/features/services/services_hub_screen.dart';
import 'package:rbc_flutter_professional/features/services/link_tools_screen.dart';import 'package:rbc_flutter_professional/features/services/notify_help_screen.dart';
import 'package:rbc_flutter_professional/features/services/about_rbc_screen.dart';import 'package:rbc_flutter_professional/features/services/village_services_screen.dart';
import 'package:rbc_flutter_professional/shared/screens/in_app_webview_screen.dart';
import 'package:rbc_flutter_professional/screens/village_people_list_screen.dart';
import 'package:rbc_flutter_professional/providers/village_provider.dart';
import 'package:rbc_flutter_professional/features/chat/live_chat_bottom_sheet.dart';
const tok=String.fromEnvironment('TOK',defaultValue:'x.eyJlbWFpbCI6ICJib3NzQHJiYy50ZXN0IiwgIm5hbWUiOiAiVGVzdCIsICJyb2xlIjogImFkbWluIiwgImV4cCI6IDQxMDI0NDQ4MDB9.x'),fund=String.fromEnvironment('FUND',defaultValue:'6b388b04ad29504dc63355b9'),api=String.fromEnvironment('API',defaultValue:'http://127.0.0.1:4100'),from=int.fromEnvironment('FROM');
class Me2 implements Identity{@override String? uid='boss';@override String? get email=>'boss@rbc.test';@override String? get name=>'Boss';@override String? get photo=>null;
 @override Future<String?> idToken({bool refresh=false})async=>'boss@rbc.test';@override Future<bool> signInWithGoogle()async=>false;@override Future<void> signInWithEmail(String a,String b)async{}@override Future<void> signUp(String a,String b,String c)async{}
 @override Future<void> resetPassword(String e)async{}@override Future<void> resendVerification()async{}@override Future<void> updateProfile({String? name,String? photo})async{}@override Future<void> signOut()async{}}
void say(String s){for(final l in s.split('\n').take(6)){print('TOUR $l');}}
Future<void> main() async{
 SteadyBinding.ensureInitialized();Steady.watchErrors();
 PlatformDispatcher.instance.onError=(e,s){say('UNCAUGHT $e ${s.toString().split('\n').take(3).join(' | ')}');return true;};
 FlutterError.onError=(d)=>say('FLUTTER ${d.exceptionAsString()}');
 Future<void> step(String n,Future<void> Function() f)async{final w=Stopwatch()..start();try{await f().timeout(const Duration(seconds:30));say('step $n ok ${w.elapsedMilliseconds}');}catch(e){say('STEPFAIL $n $e');}}
 await step('firebase',()async{await Firebase.initializeApp(options:DefaultFirebaseOptions.currentPlatform);});
 tz.initializeTimeZones();await step('roots',Steady.trustNewRoots);await step('images',ApiCache.dropOldImages);
 say('memory ${Steady.memoryMb} small ${Steady.small}');
 ApiClient.instance.dio.options.baseUrl=api;
 final p=jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(tok.split('.')[1])))) as Map;
 final me=AppUser(email:p['email'],name:p['name'],photo:'',token:tok,role:p['role']);
 await step('store',()async{final t=TokenStorage();await t.saveUser(me);say('stored ${(await t.readUser())?.email}');});
 final auth=AuthController(identity:Me2(),register:(_)async{});auth.user=me;auth.isBootstrapping=false;
 ApiClient.instance.tokenProvider=({bool force=false})async=>tok;
 final nav=GlobalKey<NavigatorState>();
 runApp(MultiProvider(providers:[ChangeNotifierProvider(create:(_)=>VillageProvider()),ChangeNotifierProvider.value(value:PanjikaNotify.instance),ChangeNotifierProvider.value(value:auth)],child:MaterialApp(navigatorKey:nav,theme:AppTheme.light,home:const AppShell())));
 await Future<void>.delayed(const Duration(seconds:12));say('shell up rss=${ProcessInfo.currentRss>>20}');
 unawaited(step('notif',()async{await RbcNotificationService.init();await RbcFirebaseNotificationService.init();}));
 await step('panjika notify',PanjikaNotify.instance.start);
 final pages=<(String,Widget Function())>[
  for(final u in ['/fund','/fund/$fund','/fund/$fund#entries','/fund/$fund#pledges','/fund/$fund#plan','/fund/$fund#report','/fund/$fund#team','/suchi','/suchi/$fund','/suchi/$fund#committee','/panjika','/panjika#/panch','/panjika#/calendar','/panjika#/tools','/posts/all','/videos','/weather','/cast','/cast/screen','/present','/upcomming','/system','/earn-view','/spend-view','/pujacada','/pujacalculation','/login',
   '/dashboard','/dashboard/finance','/dashboard/finance?tab=add-earn','/dashboard/finance?tab=puja','/dashboard/dues-center','/dashboard/dues-center?tab=ledger','/dashboard/dues-center?tab=monthly','/dashboard/pronami','/dashboard/content','/dashboard/content?tab=new-post','/dashboard/content?tab=events','/dashboard/content?tab=titles','/dashboard/members','/dashboard/members?tab=roles','/dashboard/members?tab=villagers','/dashboard/members?tab=messages','/dashboard/activity','/dashboard/activity?tab=trash','/dashboard/tools','/dashboard/tools?tab=payslip','/dashboard/tools?tab=history','/dashboard/tools?tab=links','/dashboard/settings','/dashboard/settings?tab=meet','/dashboard/settings?tab=present','/dashboard/settings?tab=server','/dashboard/profile'])(u,()=>screenFor(u)),
  ('posts',()=>const PostsScreen()),('addpost',()=>const AddPostScreen()),('profile',()=>const ProfileScreen()),('hub',()=>const ServicesHubScreen()),('links',()=>const LinkToolsScreen()),('notifyhelp',()=>const NotifyHelpScreen()),('about',()=>const AboutRbcScreen()),('village',()=>const VillageServicesScreen()),('people',()=>const VillagePeopleListScreen()),
  ('web',()=>const InAppWebViewScreen(title:'x',url:'https://example.com')),('webdead',()=>const InAppWebViewScreen(title:'x',url:'chrome://crash')),('chat',()=>const Scaffold(body:LiveChatBottomSheet()))];
 final old=int.parse((await Process.run('getprop',['ro.build.version.sdk'])).stdout.toString().trim())<26;
 for(final (i,(n,w)) in pages.indexed){if(i<from)continue;if(n=='webdead'&&old){say('skip webdead');continue;}say('$i $n rss=${ProcessInfo.currentRss>>20}');unawaited(nav.currentState!.push(PageRouteBuilder<void>(transitionDuration:Duration.zero,pageBuilder:(_,__,___)=>Builder(builder:(_)=>w()))));
  await Future<void>.delayed(const Duration(milliseconds:2500));nav.currentState!.popUntil((r)=>r.isFirst);await Future<void>.delayed(const Duration(milliseconds:700));}
 await step('calendar',()async{say('calendar ${await CalendarService().add(CalendarEntry(title:'x',date:DateTime.now(),allDay:true))}');});
 say('END rss=${ProcessInfo.currentRss>>20}');
}

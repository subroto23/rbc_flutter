import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';

/// কে লগইন করা আছে, তার প্রমাণ (Firebase)। পরীক্ষায় বদলানো যায়।
abstract class Identity {
  String? get uid;
  String? get email;
  String? get name;
  String? get photo;

  Future<String?> idToken({bool refresh = false});

  /// বাতিল করলে false।
  Future<bool> signInWithGoogle();
  Future<void> signInWithEmail(String email, String password);
  Future<void> signUp(String name, String email, String password);
  Future<void> resetPassword(String email);

  /// ই-মেইল যাচাই না হয়ে থাকলে যাচাইয়ের লিংক আবার পাঠায়
  Future<void> resendVerification();

  /// নাম ও ছবি বদলানো; null মানে আগেরটিই থাকবে।
  Future<void> updateProfile({String? name, String? photo});
  Future<void> signOut();
}

class FirebaseIdentity implements Identity {
  final _google = GoogleSignIn(scopes: ['email', 'profile'], serverClientId: AppConfig.googleServerClientId);

  FirebaseAuth get _auth => FirebaseAuth.instance;
  User? get _user => _auth.currentUser;

  @override
  String? get uid => _user?.uid;
  @override
  String? get email => _user?.email;
  @override
  String? get name => _user?.displayName;
  @override
  String? get photo => _user?.photoURL;

  @override
  Future<String?> idToken({bool refresh = false}) async => _user?.getIdToken(refresh);

  @override
  Future<bool> signInWithGoogle() async {
    final account = await _google.signIn();
    if (account == null) return false;
    final proof = await account.authentication;
    await _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: proof.idToken, accessToken: proof.accessToken),
    );
    return true;
  }

  @override
  Future<void> signInWithEmail(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  @override
  Future<void> signUp(String name, String email, String password) async {
    final made = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    await made.user?.updateDisplayName(name);
    try {
      await made.user?.sendEmailVerification();
    } catch (_) {
      // যাচাইয়ের ই-মেইল না গেলেও অ্যাকাউন্ট চলে
    }
    await _user?.reload();
  }

  @override
  Future<void> resetPassword(String email) => _auth.sendPasswordResetEmail(email: email);

  @override
  Future<void> resendVerification() async {
    if (_user?.emailVerified == false) await _user?.sendEmailVerification();
  }

  @override
  Future<void> updateProfile({String? name, String? photo}) async {
    if (name != null) await _user?.updateDisplayName(name);
    if (photo != null) await _user?.updatePhotoURL(photo);
    await _user?.reload();
  }

  @override
  Future<void> signOut() async {
    try {
      await _google.signOut();
    } catch (_) {}
    await _auth.signOut();
  }
}

# RBC Flutter Professional App

এটা আপনার React Native `rbcApps` app-এর Flutter rebuild। UI/UX professional করা হয়েছে এবং পুরো app-এ ৩টা core color system রাখা হয়েছে:

- Primary Navy: `#0B3D91`
- Accent Gold: `#F2B705`
- Soft Surface: `#F7F9FC`

## Migrated functionality

- Google login এবং existing backend token save
- Secure token storage
- Professional splash screen
- Home dashboard
- Top/bottom/banner ads
- Puja category grid
- Puja history and details
- Income details by category
- Earn list
- Spend list
- Monthly cada
- Dues screen
- Puja pronami list
- Festival list
- All posts
- My posts
- Add post with camera/gallery image upload
- Like/comment/delete post
- Profile and community pledge screen
- Firebase push token registration
- Role-based protected financial views

## First setup

```bash
flutter pub get
```

Android native files generate করতে:

```bash
flutter create . --platforms=android
```

তারপর Firebase config copy করুন:

```bash
cp android_app_config/google-services.json android/app/google-services.json
```

Package name `com.rbc15.rbc` রাখতে `android/app/build.gradle`-এ `namespace` এবং `applicationId` update করুন।

## Run

```bash
flutter run
```

## Release AAB

```bash
keytool -genkey -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

`android/key.properties` তৈরি করুন:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=app/upload-keystore.jks
```

`android/app/build.gradle` release signing config add করার template `scripts/release_signing_snippet.gradle` ফাইলে দেওয়া আছে।

Build:

```bash
flutter build appbundle --release
```

Output:

```txt
build/app/outputs/bundle/release/app-release.aab
```

## Config

`lib/core/config/app_config.dart` ফাইলে API base URL, ওয়েবসাইটের ঠিকানা ও Google server client id আছে। ছবি সার্ভারের মাধ্যমে আপলোড হয়, তাই অ্যাপে কোনো ImgBB key নেই।

## ওয়েবের নতুন ফিচার

- আগের ফিচারগুলো অ্যাপের নিজের পর্দায়, আগের ডিজাইনে থাকে।
- ওয়েবের নতুন ফিচার (পঞ্জিকা, তহবিল, কর্মসূচি, সংবাদ, ভিডিও, আবহাওয়া, ড্যাশবোর্ড) ওয়েবসাইটের পাতাই, অ্যাপের ভেতরে খোলে। ওয়েবে বদলালে অ্যাপেও সাথে সাথে বদলায়, নতুন বিল্ড লাগে না।
- নতুন পাতা যোগ করতে: `lib/core/config/site_links.dart`।
- পাতা ও অ্যাপের কথাবার্তা: `assets/site/bridge.js`, `lib/features/site/site_bridge.dart`; ওয়েবের দিকে RBCNextjs-এর `src/lib/appBridge.js`।
- লাইভ চ্যাটের Firestore নিয়ম: `firestore.rules` (Firebase Console-এ হাতে বসাতে হয়)।

## Releases

`pubspec.yaml`-এর `version: 2.1.0+3001` লাইনে সংস্করণ ও + এর পরের সংখ্যা বাড়িয়ে `main`-এ পুশ করলে `.github/workflows/release.yml` নিজে থেকে দুইটি APK (৬৪-বিট ও ৩২-বিট) বানিয়ে GitHub Release-এ প্রকাশ করে। সর্বশেষ দুইটি বিল্ড থাকে, তার আগেরগুলো মুছে যায়। ওয়েবসাইটের `/app/download` লিংক ও অ্যাপের আপডেট পাতা সবসময় সর্বশেষ Release থেকে ফাইল নেয়।

`release.yml`-এর `RELEASE_MODE: test` থাকলে বিল্ড শুধু পরীক্ষার জন্য আলাদা pre-release পাতায় যায়, কারও অ্যাপে আপডেট চায় না। `live` করলে সবার কাছে যায়।

একবারের প্রস্তুতি (২০২৭-০১-০১ তারিখে করা হয়েছে, কী বদলালে আবার লাগবে):

- Repository secret `ANDROID_KEYSTORE_BASE64`: সাইনিং কী ফাইল, base64 করা। এটি debug কী না হলে `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` ও `ANDROID_KEY_PASSWORD`-ও লাগবে।
- `android/app/release-cert-sha256.txt`: ওই কী-এর SHA-256। অন্য কী দিয়ে সাইন হলে প্রকাশ বন্ধ থাকে, কারণ সেই ফাইল মানুষের ফোনের পুরাতন অ্যাপের উপর বসবে না।

কী ফাইল কখনো রিপোজিটরিতে বা চ্যাটে দেবেন না।

## Server address

Installed apps find the server by themselves when its domain changes (`lib/core/config/server_address.dart`).

1. Start the server at the new address with the same environment values, `AUTH_ACCESS_KEY_TOKEN` included.
2. Super admin → সাইট সেটিংস → সার্ভারের ঠিকানা: enter the new address. The old server checks that the new one is ours, then sends every app there.
   The same value is `address` of the document `serverAddress` in the `appSettings` collection.
3. Keep the old server running for at least 2 days. `.github/workflows/server-address.yml` copies the new address into `server.json` once a day.
   Do not give up the old domain or Vercel project name before `server.json` shows the new address: whoever takes that name could receive logins.

If the old server is already gone, change `address` in `server.json` on GitHub. Every app reads that file when it cannot reach its server, and when it opens.

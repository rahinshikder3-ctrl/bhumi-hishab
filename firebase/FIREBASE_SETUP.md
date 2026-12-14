# ক্যাশবক্স (CashBox) — Firebase সেটআপ গাইড

এই গাইড অনুসরণ করে আপনি একই Firebase প্রজেক্টে **CashBox (User App)** এবং **CashBox Admin (Admin Panel)** যুক্ত করতে পারবেন।

## ধাপ ১: Firebase প্রজেক্ট তৈরি
1. [Firebase Console](https://console.firebase.google.com/) এ যান এবং **Create a project** ক্লিক করুন।
2. প্রজেক্টের নাম দিন: `CashBox-BD`।
3. **Authentication** চালু করুন এবং **Email/Password** (এবং চাইলে **Phone**) Sign-in method চালু করুন।
4. **Cloud Firestore** তৈরি করুন (Region হিসেবে `asia-south1 (Mumbai)` বা `asia-southeast1 (Singapore)` বেছে নিন—বাংলাদেশ থেকে সবচেয়ে দ্রুত কাজ করবে)।

## ধাপ ২: দুটি অ্যান্ড্রয়েড অ্যাপ যুক্ত করা
একই Firebase প্রজেক্টের ভেতরে দুটি Android App যোগ করুন:
1. **User App:** Package name দিন `com.cashbox.app` → `google-services.json` ডাউনলোড করে `cashbox_user/android/app/` ফোল্ডারে রাখুন।
2. **Admin App:** Package name দিন `com.cashbox.admin` → `google-services.json` ডাউনলোড করে `cashbox_admin/android/app/` ফোল্ডারে রাখুন।

অথবা FlutterFire CLI ব্যবহার করুন:
```bash
dart pub global activate flutterfire_cli
cd cashbox_user && flutterfire configure
cd ../cashbox_admin && flutterfire configure
```

## ধাপ ৩: Security Rules ডিপ্লয় করা
- `firebase/firestore.rules` ফাইলের কোড কপি করে Firebase Console → **Firestore Database → Rules** ট্যাবে পেস্ট করে **Publish** করুন।

## ধাপ ৪: প্রথম অ্যাডমিন ও গ্লোবাল কনফিগ তৈরি
1. Firebase Authentication-এ গিয়ে আপনার নিজের একটি Admin Email ও Password তৈরি করুন এবং তার **User UID** কপি করুন।
2. Firestore Database-এ `admins` নামে একটি Collection তৈরি করুন → Document ID হিসেবে ওই **User UID** দিন → ভেতরে একটি ফিল্ড দিন: `role: "super_admin"`।
3. `app_config` নামে আরেকটি Collection তৈরি করুন → Document ID দিন `global` → নিচের ফিল্ডগুলো দিন:
   - `maintenanceMode`: `false` (boolean)
   - `enableStock`: `true` (boolean)
   - `enablePdfReport`: `true` (boolean)
   - `enableTagada`: `true` (boolean)
   - `enableSubscriptions`: `true` (boolean)
   - `bkashNumber`: `"017XXXXXXXX"` (string)
   - `nagadNumber`: `"018XXXXXXXX"` (string)
   - `monthlyPrice`: `99` (number)
   - `yearlyPrice`: `999` (number)
   - `bannerTextBn`: `"ক্যাশবক্সে স্বাগতম! সহজেই আপনার দোকানের হিসাব রাখুন।"` (string)
   - `bannerTextEn`: `"Welcome to CashBox! Manage your shop accounts easily."` (string)

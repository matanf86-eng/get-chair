# Get Chair - Complete Setup Guide

## Prerequisites

1. **Flutter SDK** (3.0+)
   ```bash
   flutter --version
   ```

2. **Firebase Account**
   - Go to https://console.firebase.google.com
   - Sign in with Google account

3. **Google Cloud Account** (for Maps API)
   - Go to https://console.cloud.google.com

## Step-by-Step Setup

### 1. Clone the Project

```bash
git clone <your-repo-url>
cd get_chair
flutter pub get
```

### 2. Firebase Setup

#### 2.1 Create Firebase Project

1. Go to https://console.firebase.google.com
2. Click "Add project"
3. Name it "Get Chair" (or your choice)
4. Disable Google Analytics (optional)
5. Click "Create project"

#### 2.2 Add iOS App

1. In Firebase Console, click iOS icon
2. iOS bundle ID: `com.getchair.app`
3. Download `GoogleService-Info.plist`
4. Place it in: `ios/Runner/GoogleService-Info.plist`

#### 2.3 Add Android App

1. In Firebase Console, click Android icon
2. Android package name: `com.getchair.get_chair`
3. Download `google-services.json`
4. Place it in: `android/app/google-services.json`

#### 2.4 Configure Firebase in Code

Option A - Use FlutterFire CLI (Recommended):
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Option B - Manual:
1. Open `lib/firebase_options.dart`
2. Replace the placeholder values with your Firebase config from:
   - Firebase Console > Project Settings > Your apps
   - Copy API keys, App IDs, etc.

#### 2.5 Enable Firebase Services

In Firebase Console:

1. **Authentication**
   - Go to: Authentication > Sign-in method
   - Enable: Email/Password
   - Enable: Google (optional)

2. **Cloud Firestore**
   - Go to: Firestore Database
   - Click "Create database"
   - Start in **production mode**
   - Choose location (closest to your users)
   
3. **Firestore Rules** (Important!)
   ```javascript
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       // Users can read/write their own data
       match /users/{userId} {
         allow read, write: if request.auth != null && request.auth.uid == userId;
       }
       
       // Holders - authenticated users can read all, write own
       match /holders/{holderId} {
         allow read: if request.auth != null;
         allow write: if request.auth != null && request.auth.uid == holderId;
       }
       
       // Bookings - users can read/write their own bookings
       match /bookings/{bookingId} {
         allow read: if request.auth != null && 
           (request.auth.uid == resource.data.bookerId || 
            request.auth.uid == resource.data.holderId);
         allow create: if request.auth != null && 
           request.auth.uid == request.resource.data.bookerId;
         allow update: if request.auth != null && 
           (request.auth.uid == resource.data.bookerId || 
            request.auth.uid == resource.data.holderId);
       }
     }
   }
   ```

4. **Firestore Indexes**
   
   Go to: Firestore Database > Indexes > Add composite index
   
   Index 1:
   - Collection: `holders`
   - Fields: `status` (Ascending), `lastLocationUpdate` (Descending)
   
   Index 2:
   - Collection: `bookings`
   - Fields: `bookerId` (Ascending), `createdAt` (Descending)
   
   Index 3:
   - Collection: `bookings`
   - Fields: `holderId` (Ascending), `createdAt` (Descending)
   
   Index 4:
   - Collection: `bookings`
   - Fields: `status` (Ascending), `createdAt` (Descending)

5. **Cloud Storage** (for photos)
   - Go to: Storage
   - Click "Get started"
   - Start in production mode
   
   Storage Rules:
   ```javascript
   rules_version = '2';
   service firebase.storage {
     match /b/{bucket}/o {
       match /bookings/{bookingId}/{fileName} {
         allow read: if request.auth != null;
         allow write: if request.auth != null;
       }
     }
   }
   ```

### 3. Google Maps Setup

#### 3.1 Enable Maps API

1. Go to https://console.cloud.google.com
2. Select your project (or create new one)
3. Go to: APIs & Services > Library
4. Search and enable:
   - Maps SDK for Android
   - Maps SDK for iOS
   - Geocoding API
   - Places API (optional, for better search)

#### 3.2 Create API Keys

1. Go to: APIs & Services > Credentials
2. Click "Create Credentials" > API Key

For **Android**:
- Create key, name it "Android Maps Key"
- Restrict key > Android apps
- Add package: `com.getchair.get_chair`
- Add SHA-1 fingerprint:
  ```bash
  keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
  ```
- Copy the key
- Open `android/app/src/main/AndroidManifest.xml`
- Replace `YOUR_GOOGLE_MAPS_API_KEY_HERE` with your key

For **iOS**:
- Create key, name it "iOS Maps Key"
- Restrict key > iOS apps
- Add bundle ID: `com.getchair.app`
- Copy the key
- Open `ios/Runner/AppDelegate.swift` and add:
  ```swift
  import UIKit
  import Flutter
  import GoogleMaps

  @UIApplicationMain
  @objc class AppDelegate: FlutterAppDelegate {
    override func application(
      _ application: UIApplication,
      didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
      GMSServices.provideAPIKey("YOUR_IOS_API_KEY_HERE")
      GeneratedPluginRegistrant.register(with: self)
      return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }
  }
  ```

### 4. Build Configuration

#### Android

1. Open `android/app/build.gradle`
2. Make sure you have:
   ```gradle
   android {
       compileSdkVersion 34
       
       defaultConfig {
           applicationId "com.getchair.get_chair"
           minSdkVersion 21
           targetSdkVersion 34
       }
   }
   
   dependencies {
       implementation platform('com.google.firebase:firebase-bom:32.7.0')
   }
   ```

3. Open `android/build.gradle`
   ```gradle
   buildscript {
       dependencies {
           classpath 'com.google.gms:google-services:4.4.0'
       }
   }
   ```

4. In `android/app/build.gradle` at the bottom:
   ```gradle
   apply plugin: 'com.google.gms.google-services'
   ```

#### iOS

1. Open `ios/Podfile`
   ```ruby
   platform :ios, '13.0'
   
   target 'Runner' do
     use_frameworks!
     use_modular_headers!
     
     flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))
   end
   
   post_install do |installer|
     installer.pods_project.targets.each do |target|
       flutter_additional_ios_build_settings(target)
       target.build_configurations.each do |config|
         config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'
       end
     end
   end
   ```

2. Run:
   ```bash
   cd ios
   pod install
   cd ..
   ```

### 5. Run the App

#### iOS Simulator
```bash
flutter run -d ios
```

#### Android Emulator
```bash
flutter run -d android
```

#### Physical Device
```bash
# iOS
flutter run -d <device-id>

# Android
flutter run -d <device-id>
```

To see available devices:
```bash
flutter devices
```

## Testing the App

### Test Flow:

1. **Sign Up**
   - Open app
   - Tap "Sign Up"
   - Enter details
   - Should redirect to map

2. **Book a Seat**
   - Tap "Reserve a Seat"
   - Move map to select location
   - Tap "Confirm"
   - Select duration and coffee budget
   - Tap "Request Holder"
   - Should navigate to active booking screen

3. **Become a Holder**
   - Tap "Become a Holder"
   - Tap "Go Online"
   - You should appear on map as available holder
   - Open another device/account
   - Create booking
   - See request in holder mode
   - Tap "Accept"

4. **Complete Booking**
   - As booker, tap "I Arrived"
   - Booking should complete

## Troubleshooting

### Firebase not connecting
- Check `google-services.json` and `GoogleService-Info.plist` are in correct locations
- Run `flutterfire configure` again
- Check Firebase Console > Project Settings > Your apps

### Maps not showing
- Verify API keys are correct
- Check billing is enabled in Google Cloud Console
- Verify APIs are enabled
- Check package names/bundle IDs match

### Location not working
- Check permissions in AndroidManifest.xml and Info.plist
- On iOS simulator: Features > Location > Custom Location
- On Android emulator: Extended controls > Location

### Build errors
```bash
flutter clean
flutter pub get
cd ios && pod install && cd ..
flutter run
```

## Deploy to Production

### Android
```bash
flutter build appbundle --release
```
Upload to Google Play Console

### iOS
1. Archive in Xcode
2. Upload to App Store Connect
3. Submit for review

## Next Steps

After basic setup works:

1. **Add Stripe/Payment** - Integrate payment processing
2. **Push Notifications** - Firebase Cloud Messaging
3. **Analytics** - Firebase Analytics
4. **Crash Reporting** - Firebase Crashlytics
5. **Testing** - Add unit and widget tests

## Support

Issues? Check:
- Firebase Console logs
- Flutter console output
- `flutter doctor` for environment issues

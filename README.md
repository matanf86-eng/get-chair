# Get Chair 🪑

Reserve seats in Tel Aviv cafes by hiring people to hold them for you.

**Status:** ✅ Fully configured and ready to run!

## What's Been Set Up

✅ Firebase project: `get-chair`  
✅ Android app configured  
✅ iOS app configured  
✅ Google Maps API keys added  
✅ All config files in place  

## Quick Start

### 1. Extract and Setup

```bash
tar -xzf get_chair.tar.gz
cd get_chair
flutter pub get
```

### 2. Run the App

**iOS:**
```bash
cd ios
pod install
cd ..
flutter run -d ios
```

**Android:**
```bash
flutter run -d android
```

## Firebase Setup Required

Go to: https://console.firebase.google.com/project/get-chair

### 1. Enable Authentication
- Go to: **Authentication** → **Sign-in method**
- Enable **Email/Password**

### 2. Create Firestore Database
- Go to: **Firestore Database** → **Create database**
- Start in **production mode**
- Choose location: `us-central` or closest

### 3. Set Firestore Rules
Go to: **Firestore Database** → **Rules**, paste this:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    match /holders/{holderId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == holderId;
    }
    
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

### 4. Create Firestore Indexes
Go to: **Firestore Database** → **Indexes** → **Composite**

Create 4 indexes:

**Index 1:**
- Collection: `holders`
- Fields: `status` (Ascending), `lastLocationUpdate` (Descending)

**Index 2:**
- Collection: `bookings`
- Fields: `bookerId` (Ascending), `createdAt` (Descending)

**Index 3:**
- Collection: `bookings`
- Fields: `holderId` (Ascending), `createdAt` (Descending)

**Index 4:**
- Collection: `bookings`
- Fields: `status` (Ascending), `createdAt` (Descending)

## Google Maps Setup Required

Go to: https://console.cloud.google.com/apis/library?project=get-chair

Enable these APIs:
1. **Maps SDK for Android**
2. **Maps SDK for iOS**
3. **Geocoding API**

Your API keys are already configured in the code.

## Features

- 🔐 Login/Signup with Firebase
- 🗺️ Uber-style map interface
- 📍 Book seats by location
- ⏱️ Select duration and coffee budget
- 💰 Holder mode to earn money
- 📊 Real-time booking tracking
- 👤 User profiles and history

## Tech Stack

- Flutter 3.0+
- Firebase (Auth, Firestore, Storage)
- Google Maps
- Geolocator for GPS

## Pricing Logic

- Base: ₪20/hour
- Minimum: 15 minutes (₪5)
- Platform fee: 20% from holder
- Optional coffee budget: ₪15-30

See `SETUP.md` for detailed documentation.

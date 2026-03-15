# Worker Management App

A Flutter application for managing workers and tasks with Firebase backend.

## Quick Start

### Option 1: Automatic Setup (Recommended)

Open Terminal and run:

```bash
cd /Users/harshal.s/worker_management
./setup.sh
```

This will:
- Install Flutter (if needed)
- Get all dependencies
- Configure Android settings
- Show available devices

Then run the app:
```bash
flutter run -d chrome    # For web browser
flutter run              # For Android device/emulator
```

### Option 2: Manual Setup

1. **Install Flutter SDK:**
   ```bash
   brew install flutter
   ```

2. **Get dependencies:**
   ```bash
   cd /Users/harshal.s/worker_management
   flutter pub get
   ```

3. **Run the app:**
   ```bash
   flutter run -d chrome
   ```

---

## Firebase Setup (Already Configured)

Your Firebase project `worker-dfa6c` is configured with:
- **Android App**: `com.workermanagement.workermanagement`
- **google-services.json**: Already in `android/app/`

### Enable Additional Services in Firebase Console

Go to [Firebase Console](https://console.firebase.google.com/project/worker-dfa6c):

1. **Authentication**:
   - Enable "Phone" provider (for workers)
   - Enable "Email/Password" provider (for admins/managers)

2. **Firestore Database**:
   - Create database in production mode
   - Deploy rules from `firebase/firestore.rules`

3. **Storage**:
   - Enable Cloud Storage
   - Deploy rules from `firebase/storage.rules`

4. **Cloud Messaging** (for push notifications):
   - Already enabled with your Android app

### Add Web App (For Chrome/Browser Testing)

1. Go to Firebase Console > Project Settings > Add App > Web
2. Register app with name "Worker Management Web"
3. Copy the `appId` and update `lib/firebase_options.dart`:
   ```dart
   static const FirebaseOptions web = FirebaseOptions(
     appId: 'YOUR_NEW_WEB_APP_ID',  // Replace this line
     ...
   );
   ```

---

## Features

| Feature | Description |
|---------|-------------|
| **Authentication** | Phone OTP for workers, Email/Password for admins |
| **Task Management** | Create, assign, track tasks with priorities |
| **Real-time Comments** | Live updates using Firestore streams |
| **File Attachments** | Upload images, PDFs, documents |
| **Push Notifications** | FCM notifications for task updates |
| **Reports Dashboard** | Charts and analytics with fl_chart |

## User Roles

| Role | Auth Method | Features |
|------|-------------|----------|
| Worker | Phone OTP | View tasks, update status, comment |
| Manager | Email/Password | All worker features + create tasks, manage team |
| Admin | Email/Password | All features + user management |

---

## Project Structure

```
worker_management/
├── lib/
│   ├── main.dart              # App entry point
│   ├── firebase_options.dart  # Firebase config
│   ├── app/                   # App setup & routing
│   ├── core/                  # Theme, utils, widgets
│   ├── features/              # Feature modules
│   │   ├── auth/              # Login screens
│   │   ├── tasks/             # Task management
│   │   ├── workers/           # User management
│   │   ├── reports/           # Analytics
│   │   └── notifications/     # Notifications
│   └── services/              # Firebase services
├── android/                   # Android platform
├── web/                       # Web platform
├── firebase/                  # Cloud Functions & rules
└── pubspec.yaml               # Dependencies
```

---

## Deploying Cloud Functions

```bash
cd firebase/functions
npm install
firebase login
firebase deploy --only functions
```

---

## Troubleshooting

**Flutter not found:**
```bash
brew install flutter
export PATH="$PATH:$(brew --prefix)/opt/flutter/bin"
```

**Android SDK not found:**
- Install Android Studio from https://developer.android.com/studio
- Or run web version: `flutter run -d chrome`

**Firebase errors:**
- Ensure services are enabled in Firebase Console
- Check `firebase_options.dart` has correct credentials

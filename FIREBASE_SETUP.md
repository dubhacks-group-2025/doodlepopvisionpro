<!-- @format -->

# Firebase Setup for DoodlePop VisionOS

## Overview

This project is now configured to use Firebase Storage for managing 3D objects
in your visionOS app. The setup includes:

- Firebase Storage integration for 3D object management
- 3D object panel UI in immersive space
- GLB file loading and rendering in RealityKit
- Object management (load, unload, delete)

**Important Note**: Firebase has community support for visionOS. Most Firebase
products work as expected, but Firestore requires the source distribution when
using Swift Package Manager. This project uses Firebase Storage (not Firestore)
which works well with visionOS.

## Required Setup Steps

### 1. Firebase Project Configuration ✅ COMPLETED

Your Firebase project is already configured:

- **Project ID**: `dubhacks2025-26629`
- **Storage Bucket**: `dubhacks2025-26629.firebasestorage.app`
- **Bundle ID**: `com.kellieho.DoodlePopVisionOS`
- **GoogleService-Info.plist**: Already configured with your project details

### 2. Bundle Identifier ✅ COMPLETED

The bundle identifier is already set to `com.kellieho.DoodlePopVisionOS` which
matches your Firebase configuration.

### 3. Configure Firebase Storage Rules ⚠️ CRITICAL

**This is likely the cause of your download issues!** You need to configure
Storage rules to allow read access.

1. In Firebase Console, go to Storage → Rules
2. Replace the default rules with these rules to allow read access:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    // Allow read access to 3d_models folder
    match /3d_models/{allPaths=**} {
      allow read: if true; // Allow public read access
      allow write: if request.auth != null; // Require authentication for writes
    }
  }
}
```

3. Click "Publish" to save the rules

**If you don't do this step, the app will fail to download files from Firebase
Storage!**

### 4. Firebase Dependencies ✅ COMPLETED

The project already has Firebase iOS SDK added with the following products:

- FirebaseStorage
- FirebaseCore

## Features

### 3D Object Management

- **Load Objects**: Tap the cube icon in immersive space to open the object
  panel
- **View Objects**: See all 3D objects from your Firebase Storage bucket
- **Load/Unload**: Load GLB files into the immersive space or unload them
- **Delete**: Remove objects from Firebase Storage
- **Auto-positioning**: Loaded objects are randomly positioned in the space

### File Support

- Currently supports GLB (GLTF Binary) files
- Files are stored in the `3d_models` folder in Firebase Storage
- Objects are automatically scaled to appropriate size for visionOS

## Usage

1. Launch the app and enter immersive space
2. Tap the cube icon in the top-left corner
3. Browse your 3D objects from Firebase Storage
4. Tap "Load" to download and display objects in the space
5. Tap "Unload" to remove objects from the space
6. Tap "Delete" to permanently remove objects from Firebase Storage

## Troubleshooting

### Common Issues

1. **"No 3D objects found"**: Check that your Firebase Storage rules allow read
   access
2. **Download errors**: Verify your Firebase project configuration
3. **Objects not appearing**: Check that the GLB files are valid and in the
   correct format

### Environment Variable

**Important for visionOS**: Always open Xcode with the Firebase source
distribution:

```bash
FIREBASE_SOURCE_FIRESTORE=1 open DoodlePopVIsionOS.xcodeproj
```

**Note**: Even though this project uses Firebase Storage (not Firestore), the
environment variable is still required for proper Firebase SDK compilation on
visionOS. This is a Firebase requirement for visionOS compatibility.

## Security Notes

- The current Storage rules allow public read access to 3D objects
- Consider implementing authentication if you need to restrict access
- For production, implement proper security rules based on your requirements

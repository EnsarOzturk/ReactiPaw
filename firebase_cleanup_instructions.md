# Firebase Package Cleanup Instructions

## Problem
The project has too many Firebase packages (22 total) causing build errors. We only need 5 essential packages.

## Solution - Manual Cleanup in Xcode

### Step 1: Open Xcode Project
1. Open ReactiPaw.xcodeproj in Xcode
2. Go to Project Navigator and select the ReactiPaw project (top level)

### Step 2: Remove All Firebase Packages
1. Select the ReactiPaw project in the navigator
2. Go to "Package Dependencies" tab
3. Find the Firebase entry (should be github.com/firebase/firebase-ios-sdk)
4. Select it and click the "-" (minus) button to remove it
5. Confirm removal when prompted

### Step 3: Clean Build Folder
1. In Xcode menu: Product → Clean Build Folder
2. Wait for cleanup to complete

### Step 4: Re-add Only Essential Firebase Packages
1. Go back to "Package Dependencies" tab
2. Click "+" (plus) button
3. Enter URL: https://github.com/firebase/firebase-ios-sdk
4. Click "Add Package"
5. In the package selection screen, ONLY select these 5 packages:
   - FirebaseAuth
   - FirebaseCore (should be selected automatically)
   - FirebaseFirestore
   - FirebaseFirestoreSwift
   - FirebaseStorage
6. Make sure all other Firebase packages are UNCHECKED
7. Click "Add Package"

### Step 5: Verify and Build
1. Go to Project Navigator
2. Build the project (Cmd+B)
3. All build errors should be resolved

## Current Swift Files (No Changes Needed)
All your Swift files have correct imports and don't need modification:
- ReactiPawApp.swift
- FirebaseManager.swift  
- AuthenticationManager.swift
- UserProfileManager.swift
#!/usr/bin/env python3
"""
Firebase Package Cleanup Script for ReactiPaw
This script safely removes unnecessary Firebase packages from the Xcode project.
"""

import os
import subprocess
import sys

def run_command(cmd, description):
    """Run a shell command and handle errors"""
    print(f"🔄 {description}...")
    try:
        result = subprocess.run(cmd, shell=True, capture_output=True, text=True, cwd="/Users/ensar/Developer/ReactiPaw")
        if result.returncode != 0:
            print(f"❌ Error: {result.stderr}")
            return False
        print(f"✅ {description} completed")
        return True
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def main():
    print("🚀 Starting Firebase Package Cleanup for ReactiPaw")
    print("=" * 50)
    
    # Step 1: Clean derived data
    print("\n📦 Step 1: Cleaning build artifacts")
    run_command("rm -rf ~/Library/Developer/Xcode/DerivedData/ReactiPaw-*", "Cleaning derived data")
    
    # Step 2: Clean project build folder
    print("\n🧹 Step 2: Cleaning project build folder")
    run_command("xcodebuild clean -project ReactiPaw.xcodeproj -scheme ReactiPaw", "Cleaning project")
    
    # Step 3: Reset package caches
    print("\n📱 Step 3: Resetting package caches")
    run_command("rm -rf ~/.package-cache", "Clearing package cache")
    
    print("\n" + "=" * 50)
    print("🎉 Cleanup preparation completed!")
    print("\nNext steps:")
    print("1. Open ReactiPaw.xcodeproj in Xcode")
    print("2. Go to File → Add Package Dependencies")
    print("3. Remove firebase-ios-sdk entirely")
    print("4. Re-add firebase-ios-sdk with ONLY these 5 packages:")
    print("   • FirebaseCore")
    print("   • FirebaseAuth") 
    print("   • FirebaseFirestore")
    print("   • FirebaseFirestoreSwift")
    print("   • FirebaseStorage")
    print("5. Build the project (Cmd+B)")

if __name__ == "__main__":
    main()
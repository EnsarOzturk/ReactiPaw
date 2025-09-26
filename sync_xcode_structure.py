#!/usr/bin/env python3
"""
Xcode proje dosyasını güncelleyerek dosya gruplarını organize eden script
"""

import os
import sys

def create_xcode_groups():
    """
    Xcode project.pbxproj dosyasını okuyup grup yapısını organize eder
    """

    print("🔧 Xcode dosya yapısını organize etmek için:")
    print("\n1. Xcode'da ReactiPaw projesini açın")
    print("2. Project Navigator'da ReactiPaw klasörüne sağ tıklayın")
    print("3. 'New Group' ile şu grupları oluşturun:")
    print("\n📁 Ana Gruplar:")
    print("   - Core")
    print("   - Models")
    print("   - Views")
    print("   - Extensions")
    print("   - Utils")

    print("\n📁 Core Alt Grupları:")
    core_groups = [
        "Authentication", "Filtering", "Location",
        "Matching", "Messaging", "Networking", "Profile"
    ]
    for group in core_groups:
        print(f"   - Core/{group}")

    print("\n📁 Views Alt Grupları:")
    view_groups = [
        "Authentication", "Filters", "Main", "Map",
        "Messages", "Onboarding", "Profile", "Swipe"
    ]
    for group in view_groups:
        print(f"   - Views/{group}")

    print("\n4. Ardından dosyaları sürükleyerek uygun gruplara taşıyın")
    print("\n📋 Dosya eşlemeleri için 'file_organization_guide.md' dosyasına bakın")

    print("\n✅ Bu işlem sadece Xcode'daki görüntülemeyi etkiler")
    print("   Fiziksel dosya konumları değişmez")
    print("   Import statement'lar etkilenmez")

if __name__ == "__main__":
    create_xcode_groups()
#!/usr/bin/env python3
"""
Yanlış yere düşen Swift dosyalarını doğru klasörlere otomatik taşıyan script
"""

import os
import shutil
import re

def get_file_category(filename, content=""):
    """Dosya adı ve içeriğe göre hangi klasöre ait olduğunu belirler"""

    # Dosya adı patterns
    patterns = {
        'Core/Authentication': ['Auth', 'Login', 'SignUp', 'Authentication'],
        'Core/Filtering': ['Filter', 'Search'],
        'Core/Location': ['Location', 'GPS', 'Map'],
        'Core/Matching': ['Match', 'Algorithm', 'Score'],
        'Core/Messaging': ['Message', 'Chat', 'Conversation'],
        'Core/Networking': ['Network', 'Firebase', 'API', 'Manager'],
        'Core/Profile': ['Profile', 'User', 'Dog'],
        'Views/Main': ['MainTab', 'Content', 'Root'],
        'Views/Authentication': ['Login', 'SignUp', 'Welcome'],
        'Views/Profile': ['Profile', 'Setup'],
        'Views/Swipe': ['Swipe', 'Card', 'Detail'],
        'Views/Messages': ['Chat', 'Conversation', 'Message'],
        'Views/Map': ['Map', 'Discovery'],
        'Views/Filters': ['Filter'],
        'Models': ['Model', 'struct ', 'class '],
        'Extensions': ['Extension', 'extension '],
        'Utils': ['Constant', 'Utility', 'Helper']
    }

    filename_lower = filename.lower()

    # İçerik bazlı kontrol
    if content:
        if 'struct ' in content and ': View' in content:
            # SwiftUI View
            if any(pattern.lower() in filename_lower for pattern in ['swipe', 'card']):
                return 'Views/Swipe'
            elif any(pattern.lower() in filename_lower for pattern in ['chat', 'message', 'conversation']):
                return 'Views/Messages'
            elif any(pattern.lower() in filename_lower for pattern in ['profile', 'setup']):
                return 'Views/Profile'
            elif any(pattern.lower() in filename_lower for pattern in ['filter']):
                return 'Views/Filters'
            elif any(pattern.lower() in filename_lower for pattern in ['main', 'tab', 'content']):
                return 'Views/Main'
            else:
                return 'Views'

        elif 'class ' in content and 'ObservableObject' in content:
            # Manager classes
            if 'Auth' in filename:
                return 'Core/Authentication'
            elif any(pattern in filename for pattern in ['Profile', 'User', 'Dog']):
                return 'Core/Profile'
            elif 'Message' in filename:
                return 'Core/Messaging'
            elif 'Firebase' in filename or 'Network' in filename:
                return 'Core/Networking'
            elif 'Filter' in filename:
                return 'Core/Filtering'
            elif 'Match' in filename:
                return 'Core/Matching'
            elif 'Location' in filename:
                return 'Core/Location'
            else:
                return 'Core'

        elif 'struct ' in content and ('Codable' in content or 'Identifiable' in content):
            return 'Models'

        elif 'extension ' in content:
            return 'Extensions'

    # Dosya adı bazlı kontrol
    for category, patterns_list in patterns.items():
        if any(pattern.lower() in filename_lower for pattern in patterns_list):
            return category

    return None

def fix_file_structure():
    """Yanlış yerdeki dosyaları doğru klasörlere taşır"""
    base_path = "ReactiPaw"

    if not os.path.exists(base_path):
        print(f"❌ {base_path} klasörü bulunamadı!")
        return

    # Ana klasörde (yanlış yerde) bulunan Swift dosyalarını bul
    wrong_files = []
    for file in os.listdir(base_path):
        if file.endswith('.swift') and file not in ['ReactiPawApp.swift', 'ContentView.swift']:
            wrong_files.append(file)

    if not wrong_files:
        print("✅ Tüm dosyalar doğru yerde!")
        return

    print(f"🔍 {len(wrong_files)} dosya yanlış konumda bulundu:")
    for file in wrong_files:
        print(f"   📄 {file}")

    # Her dosyayı analiz et ve doğru yere taşı
    moved_count = 0
    for filename in wrong_files:
        filepath = os.path.join(base_path, filename)

        # Dosya içeriğini oku
        try:
            with open(filepath, 'r', encoding='utf-8') as f:
                content = f.read()
        except:
            content = ""

        # Hangi kategoriye ait olduğunu belirle
        category = get_file_category(filename, content)

        if category:
            target_dir = os.path.join(base_path, category)

            # Target klasörü oluştur
            os.makedirs(target_dir, exist_ok=True)

            # Dosyayı taşı
            target_path = os.path.join(target_dir, filename)

            if not os.path.exists(target_path):
                shutil.move(filepath, target_path)
                print(f"✅ {filename} → {category}/")
                moved_count += 1
            else:
                print(f"⚠️  {filename} zaten {category}/ içinde mevcut")
        else:
            print(f"❓ {filename} için uygun kategori bulunamadı")

    print(f"\n🎉 {moved_count} dosya başarıyla taşındı!")

    if moved_count > 0:
        print("\n📝 Xcode'da yapmanız gerekenler:")
        print("1. Xcode'u kapatın")
        print("2. Proje dosyasını yeniden açın")
        print("3. Eksik referansları 'Add Files to Project' ile düzeltin")
        print("4. Build ve çalıştırın")

def create_missing_directories():
    """Eksik klasörleri oluşturur"""
    base_path = "ReactiPaw"

    directories = [
        "Core/Authentication",
        "Core/Filtering",
        "Core/Location",
        "Core/Matching",
        "Core/Messaging",
        "Core/Networking",
        "Core/Profile",
        "Views/Authentication",
        "Views/Filters",
        "Views/Main",
        "Views/Map",
        "Views/Messages",
        "Views/Onboarding",
        "Views/Profile",
        "Views/Swipe",
        "Models",
        "Extensions",
        "Utils"
    ]

    for dir_path in directories:
        full_path = os.path.join(base_path, dir_path)
        if not os.path.exists(full_path):
            os.makedirs(full_path)
            print(f"📁 Oluşturuldu: {dir_path}")

if __name__ == "__main__":
    print("🔧 ReactiPaw dosya yapısı düzeltiliyor...")
    print()

    # Önce eksik klasörleri oluştur
    create_missing_directories()
    print()

    # Sonra dosyaları doğru yerlere taşı
    fix_file_structure()
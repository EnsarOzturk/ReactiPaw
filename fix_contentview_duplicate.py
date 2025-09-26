#!/usr/bin/env python3
"""
ContentView duplicate hatalarını güvenli şekilde düzeltir
"""

import os
import re
import shutil
from datetime import datetime

def create_backup():
    """Güvenli backup oluştur"""
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    project_file = "ReactiPaw.xcodeproj/project.pbxproj"
    backup_file = f"{project_file}.fix_backup_{timestamp}"

    shutil.copy2(project_file, backup_file)
    print(f"💾 Backup oluşturuldu: {backup_file}")
    return backup_file

def fix_contentview_duplicates():
    """ContentView duplicate'larını temizle"""
    project_file = "ReactiPaw.xcodeproj/project.pbxproj"

    # Backup al
    backup_file = create_backup()

    # Dosyayı oku
    with open(project_file, 'r', encoding='utf-8') as f:
        content = f.read()

    print("🔍 ContentView referansları analiz ediliyor...")

    # UUID'leri tespit et
    uuid1 = "FCADC7042E7199470035D347"  # Eski
    uuid2 = "FCD292342E82D3500077DD09"  # Yeni - Views/Main'deki

    print(f"🗑️ Kaldırılacak UUID (eski): {uuid1}")
    print(f"✅ Korunacak UUID (yeni): {uuid2}")

    # UUID1'in tüm referanslarını kaldır
    patterns_to_remove = [
        # Build file entry
        rf'\s*{uuid1}\s*/\*\s*ContentView\.swift\s*in Sources\s*\*/\s*=\s*{{[^}}]+}};',
        # File reference entry
        rf'\s*{uuid1}\s*/\*\s*ContentView\.swift\s*\*/\s*=\s*{{[^}}]+}};',
        # Group reference
        rf'\s*{uuid1}\s*/\*\s*ContentView\.swift\s*\*/,?',
        # Sources phase reference
        rf'\s*{uuid1}\s*/\*\s*ContentView\.swift\s*in Sources\s*\*/,?'
    ]

    removed_count = 0
    for pattern in patterns_to_remove:
        matches = re.findall(pattern, content, re.MULTILINE | re.DOTALL)
        if matches:
            print(f"🗑️ {len(matches)} match bulundu ve kaldırıldı")
            content = re.sub(pattern, '', content, flags=re.MULTILINE | re.DOTALL)
            removed_count += len(matches)

    # Gereksiz boş satırları temizle
    content = re.sub(r'\n\s*\n\s*\n', '\n\n', content)

    # Dosyayı kaydet
    with open(project_file, 'w', encoding='utf-8') as f:
        f.write(content)

    print(f"✅ {removed_count} duplicate referans kaldırıldı")

    # Doğrulama yap
    verify_fix()

    return True

def verify_fix():
    """Düzeltmenin başarılı olup olmadığını kontrol et"""
    project_file = "ReactiPaw.xcodeproj/project.pbxproj"

    with open(project_file, 'r', encoding='utf-8') as f:
        content = f.read()

    contentview_count = content.count("ContentView.swift")
    print(f"📊 Kalan ContentView referansı: {contentview_count}")

    if contentview_count <= 4:  # Normal: file ref, build file, group, sources
        print("✅ Duplicate problemi çözüldü!")
        return True
    else:
        print("⚠️ Hala fazla referans var, manuel kontrol gerekli")
        return False

def main():
    print("🔧 ContentView Duplicate Fixer")
    print("=" * 50)

    project_file = "ReactiPaw.xcodeproj/project.pbxproj"

    if not os.path.exists(project_file):
        print("❌ Proje dosyası bulunamadı!")
        return

    # Mevcut durumu göster
    with open(project_file, 'r', encoding='utf-8') as f:
        content = f.read()

    initial_count = content.count("ContentView.swift")
    print(f"🔍 Başlangıç ContentView referansı: {initial_count}")

    if initial_count <= 4:
        print("✅ Duplicate problemi yok!")
        return

    # Düzeltmeyi yap
    success = fix_contentview_duplicates()

    if success:
        print("\n🎉 İşlem tamamlandı!")
        print("\n📝 Şimdi yapın:")
        print("1. Xcode'u kapatın")
        print("2. Derived Data temizleyin:")
        print("   rm -rf ~/Library/Developer/Xcode/DerivedData/ReactiPaw*")
        print("3. Xcode'u açın")
        print("4. Clean Build Folder (Cmd+Shift+K)")
        print("5. iPhone'unuzda çalıştırın (Cmd+R)")
    else:
        print("❌ Düzeltme başarısız!")

if __name__ == "__main__":
    main()
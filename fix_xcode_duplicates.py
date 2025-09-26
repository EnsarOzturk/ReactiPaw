#!/usr/bin/env python3
"""
Xcode duplicate references sorununu çözen script
"""

import os
import re
import shutil

def clean_xcode_duplicates():
    """Xcode proje dosyasındaki duplicate file references'ları temizler"""

    project_file = "ReactiPaw.xcodeproj/project.pbxproj"

    if not os.path.exists(project_file):
        print("❌ project.pbxproj dosyası bulunamadı!")
        return

    print("🔍 Xcode proje dosyası analiz ediliyor...")

    # Backup oluştur
    backup_file = project_file + ".backup"
    shutil.copy2(project_file, backup_file)
    print(f"💾 Backup oluşturuldu: {backup_file}")

    # Proje dosyasını oku
    with open(project_file, 'r', encoding='utf-8') as f:
        content = f.read()

    # Duplicate ContentView referanslarını bul
    content_view_pattern = r'[A-Z0-9]+\s*/\*\s*ContentView\.swift\s*\*/.*?;'
    matches = re.findall(content_view_pattern, content, re.DOTALL)

    print(f"📄 Bulunan ContentView referansları: {len(matches)}")

    if len(matches) <= 1:
        print("✅ Duplicate referans bulunamadı, sorun başka bir yerde olabilir")
        return

    # En güncel referansı bul (Views/Main içindeki)
    main_view_refs = [m for m in matches if 'Views/Main' in m]
    old_refs = [m for m in matches if 'Views/Main' not in m]

    print(f"🔄 Ana referans sayısı: {len(main_view_refs)}")
    print(f"❌ Eski referans sayısı: {len(old_refs)}")

    # Eski referansları kaldır
    for old_ref in old_refs:
        content = content.replace(old_ref, '', 1)
        print(f"🗑️ Kaldırılan referans: {old_ref[:50]}...")

    # Güncellenmiş içeriği kaydet
    with open(project_file, 'w', encoding='utf-8') as f:
        f.write(content)

    print("✅ Duplicate referanslar temizlendi!")
    print("\n📝 Xcode'da yapmanız gerekenler:")
    print("1. Xcode'u kapatın")
    print("2. Proje dosyasını yeniden açın")
    print("3. Clean Build Folder (Cmd+Shift+K)")
    print("4. Build (Cmd+B)")

def check_build_phases():
    """Build phases'de duplicate entries olup olmadığını kontrol eder"""
    print("\n🔍 Build phases kontrol ediliyor...")

    project_file = "ReactiPaw.xcodeproj/project.pbxproj"

    with open(project_file, 'r', encoding='utf-8') as f:
        content = f.read()

    # Compile Sources phase'i bul
    compile_sources_pattern = r'/\* Sources \*/.*?files = \((.*?)\);'
    sources_match = re.search(compile_sources_pattern, content, re.DOTALL)

    if sources_match:
        sources_content = sources_match.group(1)
        contentview_refs = sources_content.count('ContentView.swift')

        print(f"📊 Compile Sources'da ContentView referansı: {contentview_refs}")

        if contentview_refs > 1:
            print("⚠️ Build phases'de duplicate entry bulundu!")
            return True
        else:
            print("✅ Build phases temiz")
            return False

    return False

def main():
    print("🔧 Xcode Duplicate References Temizleyici")
    print("=" * 50)

    # Duplicate references'ları temizle
    clean_xcode_duplicates()

    # Build phases'i kontrol et
    has_build_duplicate = check_build_phases()

    if has_build_duplicate:
        print("\n⚠️ Build phases'de manuel temizlik gerekli:")
        print("1. Xcode'da Target'ı seç")
        print("2. Build Phases → Compile Sources")
        print("3. ContentView.swift duplicate'larını kaldır")

if __name__ == "__main__":
    main()
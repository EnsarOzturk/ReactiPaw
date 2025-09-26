#!/usr/bin/env python3
"""
Güvenli Xcode proje dosyası düzeltici - Backup ile birlikte
"""

import os
import re
import shutil
from datetime import datetime

def create_timestamped_backup():
    """Zaman damgalı backup oluştur"""
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    project_file = "ReactiPaw.xcodeproj/project.pbxproj"
    backup_file = f"{project_file}.backup_{timestamp}"

    shutil.copy2(project_file, backup_file)
    print(f"💾 Güvenli backup oluşturuldu: {backup_file}")
    return backup_file

def validate_project_file(file_path):
    """Proje dosyasının geçerli olup olmadığını kontrol et"""
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            content = f.read()

        # Temel yapı kontrolleri
        if not content.startswith('// !$*UTF8*$!'):
            return False, "UTF8 header eksik"

        if not content.rstrip().endswith('}'):
            return False, "Dosya düzgün kapanmamış"

        # Brace balance kontrolü
        open_braces = content.count('{')
        close_braces = content.count('}')
        if open_braces != close_braces:
            return False, f"Brace dengesizliği: {open_braces} açık, {close_braces} kapalı"

        return True, "Dosya geçerli"

    except Exception as e:
        return False, f"Okuma hatası: {e}"

def safe_remove_duplicates():
    """Güvenli duplicate removal"""
    project_file = "ReactiPaw.xcodeproj/project.pbxproj"

    # İlk olarak backup al
    backup_file = create_timestamped_backup()

    # Dosyayı doğrula
    is_valid, message = validate_project_file(project_file)
    if not is_valid:
        print(f"❌ Proje dosyası geçersiz: {message}")
        return False

    print("✅ Proje dosyası geçerli, düzeltme başlıyor...")

    # İçeriği oku
    with open(project_file, 'r', encoding='utf-8') as f:
        content = f.read()

    original_content = content

    # ContentView duplicate'larını güvenli şekilde temizle
    # Sadece açık duplicate'ları kaldır

    # 1. Aynı UUID ile birden fazla referans varsa en son olanı tut
    contentview_pattern = r'([A-F0-9]+)\s*/\*\s*ContentView\.swift\s*\*/'
    matches = re.findall(contentview_pattern, content)

    if len(matches) > 1:
        print(f"🔍 {len(matches)} ContentView referansı bulundu")

        # En yaygın UUID'yi bul ve diğerlerini kaldır
        uuid_counts = {}
        for uuid in matches:
            uuid_counts[uuid] = uuid_counts.get(uuid, 0) + 1

        # En az kullanılan UUID'leri kaldır
        most_common_uuid = max(uuid_counts.keys(), key=lambda x: uuid_counts[x])

        for uuid in uuid_counts:
            if uuid != most_common_uuid:
                print(f"🗑️ Kaldırılıyor: {uuid}")
                # Bu UUID'nin tüm referanslarını kaldır
                content = re.sub(rf'{uuid}\s*/\*\s*ContentView\.swift\s*\*/[^;]*;?\s*', '', content, flags=re.MULTILINE)

    # Dosyayı kaydet
    with open(project_file, 'w', encoding='utf-8') as f:
        f.write(content)

    # Tekrar doğrula
    is_valid, message = validate_project_file(project_file)
    if not is_valid:
        print(f"❌ Düzeltme sonrası dosya bozuldu: {message}")
        print("🔄 Backup'tan geri yükleniyor...")
        shutil.copy2(backup_file, project_file)
        return False

    print("✅ Duplicate'lar güvenli şekilde kaldırıldı")
    return True

def main():
    print("🔧 Güvenli Xcode Proje Düzelticisi")
    print("=" * 50)

    project_file = "ReactiPaw.xcodeproj/project.pbxproj"

    if not os.path.exists(project_file):
        print("❌ Proje dosyası bulunamadı!")
        return

    # İlk durum kontrolü
    is_valid, message = validate_project_file(project_file)
    print(f"📋 İlk durum: {message}")

    if is_valid:
        print("✅ Proje dosyası zaten geçerli!")
        print("\n🚀 Şimdi Xcode'u açabilirsiniz!")
    else:
        print("⚠️ Proje dosyası düzeltilmeli")
        success = safe_remove_duplicates()

        if success:
            print("✅ Düzeltme başarılı!")
        else:
            print("❌ Düzeltme başarısız!")

    print("\n📝 Xcode'da yapılacaklar:")
    print("1. Xcode'u açın")
    print("2. Eğer missing files varsa 'Locate in Finder' ile düzeltin")
    print("3. Clean Build Folder (Cmd+Shift+K)")
    print("4. Build (Cmd+B)")

if __name__ == "__main__":
    main()
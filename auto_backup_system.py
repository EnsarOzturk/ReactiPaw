#!/usr/bin/env python3
"""
Otomatik Xcode proje backup sistemi
"""

import os
import shutil
import time
from datetime import datetime

def create_backup():
    """Otomatik backup oluştur"""
    project_file = "ReactiPaw.xcodeproj/project.pbxproj"
    backup_dir = ".project_backups"

    if not os.path.exists(project_file):
        return

    # Backup klasörü oluştur
    os.makedirs(backup_dir, exist_ok=True)

    # Zaman damgalı backup
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    backup_file = f"{backup_dir}/project_backup_{timestamp}.pbxproj"

    shutil.copy2(project_file, backup_file)
    print(f"💾 Backup oluşturuldu: {backup_file}")

    # Eski backup'ları temizle (10 tane tut)
    cleanup_old_backups(backup_dir)

def cleanup_old_backups(backup_dir, keep_count=10):
    """Eski backup'ları temizle"""
    backups = [f for f in os.listdir(backup_dir) if f.startswith("project_backup_")]
    backups.sort(reverse=True)  # En yeni önce

    if len(backups) > keep_count:
        for old_backup in backups[keep_count:]:
            os.remove(os.path.join(backup_dir, old_backup))
            print(f"🗑️ Eski backup silindi: {old_backup}")

def setup_git_hooks():
    """Git hook'larını kur"""
    pre_commit_hook = """#!/bin/bash
# Otomatik proje backup hook'u

echo "💾 Proje dosyası backup'ı alınıyor..."
python3 auto_backup_system.py --backup-only

echo "🔍 Proje dosyası kontrol ediliyor..."
python3 safe_project_fixer.py --validate-only

if [ $? -ne 0 ]; then
    echo "❌ Proje dosyası hatası bulundu!"
    exit 1
fi

echo "✅ Proje dosyası sağlıklı"
"""

    hook_file = ".git/hooks/pre-commit"
    os.makedirs(".git/hooks", exist_ok=True)

    with open(hook_file, 'w') as f:
        f.write(pre_commit_hook)

    os.chmod(hook_file, 0o755)
    print(f"✅ Git hook kuruldu: {hook_file}")

def main():
    import sys

    if "--backup-only" in sys.argv:
        create_backup()
        return

    print("🔧 Otomatik Backup Sistemi Kurulumu")
    print("=" * 50)

    # İlk backup'ı al
    create_backup()

    # Git hook'larını kur
    setup_git_hooks()

    print("\n✅ Otomatik backup sistemi kuruldu!")
    print("\n📋 Özellikler:")
    print("- Her commit öncesi otomatik backup")
    print("- En son 10 backup'ı tutar")
    print("- Proje dosyası sağlık kontrolü")

    print("\n🚀 Manuel backup almak için:")
    print("python3 auto_backup_system.py --backup-only")

if __name__ == "__main__":
    main()
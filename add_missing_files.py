#!/usr/bin/env python3
"""
Xcode'da eksik dosyaları project'e tekrar ekleyen script
"""

import os
import re
import uuid

def add_file_to_xcode_project(file_path, project_file="ReactiPaw.xcodeproj/project.pbxproj"):
    """Dosyayı Xcode project dosyasına ekler"""

    if not os.path.exists(file_path):
        print(f"❌ Dosya bulunamadı: {file_path}")
        return False

    if not os.path.exists(project_file):
        print(f"❌ Proje dosyası bulunamadı: {project_file}")
        return False

    print(f"📁 Dosya ekleniyor: {file_path}")

    # Proje dosyasını oku
    with open(project_file, 'r', encoding='utf-8') as f:
        content = f.read()

    # Dosya zaten var mı kontrol et
    if os.path.basename(file_path) in content:
        print(f"⚠️ Dosya zaten proje dosyasında mevcut: {os.path.basename(file_path)}")
        return True

    # Yeni UUID'ler oluştur
    file_ref_uuid = ''.join([f"{ord(c):02X}" for c in str(uuid.uuid4())[:24]])
    build_file_uuid = ''.join([f"{ord(c):02X}" for c in str(uuid.uuid4())[:24]])

    filename = os.path.basename(file_path)
    relative_path = file_path.replace("ReactiPaw/", "")

    # PBXFileReference ekle
    file_reference = f'\t\t{file_ref_uuid} /* {filename} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {filename}; sourceTree = "<group>"; }};'

    # PBXBuildFile ekle
    build_file = f'\t\t{build_file_uuid} /* {filename} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ref_uuid} /* {filename} */; }};'

    # PBXFileReference section'ı bul ve ekle
    file_ref_section = re.search(r'(/\* Begin PBXFileReference section \*/.*?)(/\* End PBXFileReference section \*/)', content, re.DOTALL)
    if file_ref_section:
        new_content = content[:file_ref_section.end(1)] + "\n" + file_reference + "\n" + content[file_ref_section.start(2):]
        content = new_content

    # PBXBuildFile section'ı bul ve ekle
    build_file_section = re.search(r'(/\* Begin PBXBuildFile section \*/.*?)(/\* End PBXBuildFile section \*/)', content, re.DOTALL)
    if build_file_section:
        new_content = content[:build_file_section.end(1)] + "\n" + build_file + "\n" + content[build_file_section.start(2):]
        content = new_content

    # Group'a ekle (Views/Main group)
    main_group_pattern = r'(/\* Main \*/.*?children = \()(.*?)(\);)'
    main_group_match = re.search(main_group_pattern, content, re.DOTALL)
    if main_group_match:
        children_content = main_group_match.group(2)
        new_child = f'\n\t\t\t\t{file_ref_uuid} /* {filename} */,'
        new_children = children_content + new_child
        new_content = content[:main_group_match.start(2)] + new_children + content[main_group_match.end(2):]
        content = new_content

    # Compile Sources phase'e ekle
    compile_sources_pattern = r'(/\* Sources \*/.*?files = \()(.*?)(\);)'
    sources_match = re.search(compile_sources_pattern, content, re.DOTALL)
    if sources_match:
        files_content = sources_match.group(2)
        new_file = f'\n\t\t\t\t{build_file_uuid} /* {filename} in Sources */,'
        new_files = files_content + new_file
        new_content = content[:sources_match.start(2)] + new_files + content[sources_match.end(2):]
        content = new_content

    # Güncellenmiş içeriği kaydet
    with open(project_file, 'w', encoding='utf-8') as f:
        f.write(content)

    print(f"✅ Dosya başarıyla eklendi: {filename}")
    return True

def main():
    print("🔧 Eksik Dosyaları Xcode'a Ekleme Aracı")
    print("=" * 50)

    # Eksik olabilecek dosyaları kontrol et ve ekle
    missing_files = [
        "ReactiPaw/Views/Main/ContentView.swift",
        "ReactiPaw/Views/Main/RootView.swift"
    ]

    for file_path in missing_files:
        if os.path.exists(file_path):
            add_file_to_xcode_project(file_path)
        else:
            print(f"⏭️ Dosya bulunamadı, atlaniyor: {file_path}")

    print("\n✅ İşlem tamamlandı!")
    print("\n📝 Xcode'da yapmanız gerekenler:")
    print("1. Xcode'u kapatıp yeniden açın")
    print("2. Clean Build Folder (Cmd+Shift+K)")
    print("3. Build (Cmd+B)")

if __name__ == "__main__":
    main()
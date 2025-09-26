# Xcode'da Dosya Ekleme - Doğru Yöntemler

## ❌ YANLIŞ: Group'a sağ tık → New File
Bu yöntem dosyayı root klasöre atar, fiziksel yapı bozulur!

## ✅ DOĞRU Yöntem 1: Önce Terminal, Sonra Xcode

```bash
# 1. Terminal'de doğru klasöre git
cd ReactiPaw/Views/Profile

# 2. Dosyayı oluştur
touch NewProfileView.swift

# 3. Xcode'da File → Add Files to "ReactiPaw"
# 4. Dosyayı seç, "Create groups" ile ekle
```

## ✅ DOĞRU Yöntem 2: Xcode'da Save Lokasyonunu Değiştir

1. **Group'a sağ tık → New File**
2. **Template seç**
3. **ÖNEMLİ: Save dialog'da klasör değiştir!**
   - Default: `/Users/ensar/Developer/ReactiPaw/ReactiPaw/`
   - Doğru: `/Users/ensar/Developer/ReactiPaw/ReactiPaw/Views/Profile/`

## ✅ DOĞRU Yöntem 3: Folder References Kullan

1. **Xcode'da gruplari sil**
2. **Fiziksel klasörleri Xcode'a sürükle**
3. **"Create folder references" seç**
4. **Sarı klasör ikonları oluşur (mavi değil)**
5. **Artık dosyalar otomatik doğru yere gider!**

## Otomatik Kontrol Scripti:

Her geliştirme sonrası çalıştır:
```bash
python3 fix_file_structure.py
```

## Git Hook (İleri Seviye):

```bash
# .git/hooks/pre-commit dosyasına ekle
#!/bin/bash
python3 fix_file_structure.py
if [ $? -ne 0 ]; then
    echo "Dosya yapısı hatası düzeltildi, tekrar commit et"
    exit 1
fi
```

Bu sayede her commit öncesi otomatik kontrol edilir!
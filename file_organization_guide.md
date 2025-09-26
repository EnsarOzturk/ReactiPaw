# ReactiPaw Dosya Organizasyon Rehberi

## Mevcut Dosyaları Şu Gruplara Taşıyın:

### Core/Authentication/
- AuthenticationManager.swift

### Core/Filtering/
- FilterManager.swift

### Core/Location/
- LocationManager.swift

### Core/Matching/
- MatchingEngine.swift

### Core/Messaging/
- MessageManager.swift

### Core/Networking/
- FirebaseManager.swift
- RobustFirebaseManager.swift
- OfflineProfileManager.swift

### Core/Profile/
- DogProfileManager.swift
- UserProfileManager.swift

### Models/
- DogProfile.swift
- User.swift
- Message.swift

### Views/Main/
- MainTabView.swift
- ContentView.swift

### Views/Authentication/
- (Authentication view dosyaları)

### Views/Profile/
- DogProfileSetupView.swift
- UserProfileSetupView.swift

### Views/Swipe/
- SwipeStackView.swift
- SwipeCardView.swift
- DogDetailView.swift

### Views/Messages/
- ConversationListView.swift
- ChatView.swift

### Views/Map/
- MapDiscoveryView.swift

### Views/Filters/
- FilterView.swift

### Extensions/
- View+Extensions.swift

### Utils/
- Constants.swift

## Xcode'da Yapılacaklar:

1. Project Navigator'da grupları oluşturun
2. Dosyaları sürükle-bırak ile gruplar arasında taşıyın
3. "Move" seçeneğini seçin (Copy değil)
4. Fiziksel dosya konumları aynı kalır, sadece Xcode'daki organizasyon değişir

## Önemli:
- Dosyaları taşırken "Move" seçin, "Copy" değil
- Build Phase'lerde Target Membership'lerin korunduğundan emin olun
- Import statement'ları değişmez çünkü dosyalar aynı target içinde kalır
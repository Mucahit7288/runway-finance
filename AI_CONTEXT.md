# 🧠 LEİTAWALLET — PROJE HAFIZA VE MİMARİ HARİTASI (`AI_CONTEXT.md`)

> ⚠️ **YAPAY ZEKA VE AJANLAR İÇİN ZORUNLU KURAL (TOKEN & CONTEXT SAVING RULE):**  
> **HERHANGİ BİR YENİ OTURUM VEYA GÖREV BAŞLADIĞINDA TÜM KOD TABANINI RASTGELE TARAMAK (GLOB/RECURSIVE SEARCH YAPMAK) KESİNLİKLE YASAKTIR.**  
> İlk adım olarak **MUTLAKA BU DOSYAYI (`AI_CONTEXT.md`) OKUYUN.**  
> Projenin mimarisi, provider ilişkileri, veritabanı şeması ve ekran akışları aşağıda eksiksiz belgelenmiştir. Sadece görevinizle ilgili spesifik dosyayı açıp işlem yapın!

---

## 1. 🏗️ Proje Genel Mimarisi & Klasör Hiyerarşisi

Proje **Feature-First (Özellik Odaklı)** temiz mimari ve **Flutter Riverpod** reaktif durum yönetimi kullanır. Yerel veri saklama için **SQLite / Drift** kullanılmaktadır.

```
LeitaWalletApp/
├── AI_CONTEXT.md                    # 📌 Bu hafıza dokümanı (Tek gerçek mimari kaynak)
├── pubspec.yaml                     # Drift, Riverpod, FlChart, PathProvider vb. bağımlılıklar
├── analysis_options.yaml            # Linter & exclude kuralları
├── assets/                          # İkonlar ve görseller
└── lib/
    ├── main.dart                    # Uygulama başlangıcı, tema, 5 sekmeli MainNavigationScreen
    ├── core/                        # Çekirdek yardımcılar ve sabitler
    │   ├── constants/
    │   │   ├── app_colors.dart      # Stitch Finance Hub renk paleti (onSurface, secondary, surface vb.)
    │   │   └── app_constants.dart   # Metin ve genel sabitler
    │   ├── theme/
    │   │   └── app_theme.dart       # Açık ve koyu tema tanımları
    │   ├── utils/
    │   │   ├── calculation_utils.dart # formatCurrency (1.250,00 ₺), dailySafeLimit, percentage
    │   │   └── notification_service.dart # Yerel bildirim servisi
    │   └── providers/
    │       └── database_provider.dart # appDatabaseProvider (Drift AppDatabase singleton)
    │
    ├── data/                        # Veritabanı ve Repository katmanı
    │   ├── database/
    │   │   └── app_database.dart    # Drift SQLite veritabanı tanımı
    │   └── repositories/
    │       ├── account_repository.dart      # 💳 Hesap CRUD (Banka, Kredi Kartı, Nakit, Yatırım)
    │       ├── subscription_repository.dart # 🔁 Abonelik meta ve ödeme geçmişi (Mükerrerlik korumalı)
    │       ├── capital_repository.dart      # 💰 Sermaye, bütçe ve harcama kayıtları
    │       └── category_repository.dart     # 🏷️ Kategori tanımları ve ikonları
    │
    └── features/                    # Uygulama modülleri
        ├── dashboard/               # 🏠 Ana Sayfa (Sekme indeksi: 2)
        │   ├── presentation/
        │   │   ├── dashboard_screen.dart    # Dinamik karşılama, Varlık Kartı, Sparkline, Gelir/Gider
        │   │   └── notifications_screen.dart
        │   └── providers/
        │       └── capital_provider.dart    # capitalProvider, CapitalNotifier, CapitalState
        │
        ├── transactions/            # 💼 Cüzdan & İşlemler (Sekme indeksi: 0)
        │   ├── presentation/
        │   │   ├── transactions_screen.dart # Cüzdan Genel Bakış (Hesap CRUD) + İşlem Geçmişi
        │   │   ├── add_transaction_screen.dart # Gelir/Gider/Transfer ekleme (Ekrana sığan tuş takımı)
        │   │   ├── transaction_detail_screen.dart # İşlem detayı, silme, paylaşma
        │   │   └── account_detail_screen.dart
        │   └── providers/
        │       └── account_provider.dart    # accountsProvider, totalAccountsBalanceProvider
        │
        ├── subscriptions/           # 🔁 Abonelikler (Sekme indeksi: 1)
        │   ├── presentation/
        │   │   ├── subscriptions_screen.dart # Aktif/Tüm abonelikler, ödeme toggle'ı
        │   │   └── add_subscription_screen.dart # Yeni abonelik ekleme (Dinamik hesap seçici)
        │   └── providers/
        │       └── subscriptions_provider.dart # subscriptionsProvider, SubscriptionsNotifier
        │
        ├── analytics/               # 📊 Analiz (Sekme indeksi: 3)
        │   └── presentation/
        │       └── analytics_screen.dart    # Kategori dağılımı, aylık grafikler
        │
        ├── debts/                   # 🤝 Borç / Alacak & Krediler
        │   ├── presentation/
        │   │   ├── debts_screen.dart
        │   │   └── loan_detail_screen.dart
        │   └── providers/
        │       └── debts_provider.dart
        │
        ├── ai_advisor/              # 🤖 Yapay Zeka Finans Asistanı
        │   └── presentation/
        │       └── ai_advisor_screen.dart
        │
        ├── settings/                # ⚙️ Ayarlar (Sekme indeksi: 4)
        │   └── presentation/
        │       ├── settings_screen.dart     # Profil, genel ayarlar, dil, bildirimler
        │       └── profile_security_screen.dart # Profil & 2FA / Biyometrik güvenlik
        │
        └── auth/                    # 🔐 Giriş & Kimlik Doğrulama
            └── presentation/
                └── login_screen.dart        # PIN / Şifre girişi
```

---

## 2. 🔄 Sekmeler ve Navigasyon Haritası (`main.dart`)

Uygulamanın alt navigasyon çubuğu (`NavigationBar`) 5 ana sekmeden oluşur:
- **İndeks 0:** `TransactionsScreen` (Cüzdan — Hesaplar, Varlıklar ve İşlem Geçmişi)
- **İndeks 1:** `SubscriptionsScreen` (Abonelikler)
- **İndeks 2:** `DashboardScreen` (Ana Sayfa / Home — Varsayılan başlangıç sekmesi)
- **İndeks 3:** `AnalyticsScreen` (Finansal Analiz & Grafikler)
- **İndeks 4:** `SettingsScreen` (Kullanıcı Ayarları & Güvenlik)

### Global Sekme Değiştirme
Herhangi bir widget veya ekrandan sekme değiştirmek için:
```dart
ref.read(currentTabProvider.notifier).state = 0; // Cüzdan sekmesine git
ref.read(currentTabProvider.notifier).state = 4; // Ayarlar sekmesine git
```
Cüzdan içi alt sekme değişimi (Genel Bakış = 0, İşlem Geçmişi = 1):
```dart
ref.read(walletInitialSubTabProvider.notifier).state = 1;
ref.read(currentTabProvider.notifier).state = 0;
```

---

## 3. 🗄️ Veritabanı Şeması & Tablo İlişkileri

Veritabanı `sqlite3` ve `Drift` tabanlıdır. Tablolar `AppDatabase` üzerinden yönetilir:

### 1. `accounts` Tablosu
Hesapların tutulduğu tablo:
- `id` (INTEGER PRIMARY KEY AUTOINCREMENT)
- `name` (TEXT): Hesap adı (örn: "Ziraat Bankası", "Nakit Cüzdan")
- `type` (TEXT): `bankAccount`, `creditCard`, `cash`, `investment`
- `balance` (REAL): Güncel bakiye (örn: `0.00`)
- `iban` (TEXT): Opsiyonel IBAN
- `is_active` (INTEGER): 1 = aktif, 0 = silinmiş (soft delete)
- `created_at` (TEXT ISO8601)

### 2. `subscription_meta` Tablosu
Abonelik ek verileri (seçili hesap bağlantısı):
- `subscription_id` (INTEGER PRIMARY KEY)
- `account_id` (INTEGER): `accounts.id` referansı
- `account_name` (TEXT)

### 3. `subscription_payments` Tablosu (Mükerrer Ödeme Koruması)
Aboneliklerin hangi ay/yılda ödendiğini ve hangi hesaptan ne kadar düşüldüğünü izler:
- `id` (INTEGER PRIMARY KEY AUTOINCREMENT)
- `subscription_id` (INTEGER)
- `year` (INTEGER): Örn: 2026
- `month` (INTEGER): Örn: 10
- `amount` (REAL): Düşülen tutar
- `account_id` (INTEGER): Para düşülen hesap
- `paid_at` (TEXT)
- **UNIQUE KISITI:** `(subscription_id, year, month)` çifti tekildir. Aynı ay için mükerrer tahsilat yapılamaz!

### 4. `transactions` & `capital` Tabloları
Gelir, gider ve bütçe hareketlerini tutar.

---

## 4. ⚡ Riverpod State Management & Notifier Kuralları

### `accountsProvider` (`AccountsNotifier`)
- `loadAccounts()`: Aktif hesapları çeker.
- `addAccount(...)`: Yeni hesap ekler.
- `updateAccount(...)`: Hesap bilgilerini günceller.
- `deleteAccount(id)`: Hesabı soft delete yapar.
- `deductFromAccount(accountId, amount)`: Hesabın bakiyesinden para düşer.
- `refundToAccount(accountId, amount)`: Hesabın bakiyesine para iade eder.
- `totalAccountsBalanceProvider`: Tüm aktif hesapların toplam bakiyesini dinamik hesaplar.

### `subscriptionsProvider` (`SubscriptionsNotifier`)
- `togglePaid(...)`:
  - `Ödenmedi -> Ödendi`: Sadece bu ay henüz ödenmemişse `recordPayment` çağrılır. Başarılı olursa seçili hesaptan para düşülür (`deductFromAccount`) ve sermayeye yansıtılır (`addManualExpense`).
  - `Ödendi -> Ödenmedi`: `revertPayment` ile ödeme kaydı silinir. Düşülen tutar hesaba **tam olarak iade edilir** (`refundToAccount`) ve sermaye gideri geri alınır (`refundExpense`).

### `capitalProvider` (`CapitalNotifier`)
- `addManualExpense(...)`: Gider ekler, kalan sermayeyi azaltır.
- `refundExpense(...)`: Gideri iptal eder/iade eder, kalan sermayeyi artırır.
- `addCapitalInflow(...)`: Sermaye girişi ekler.

---

## 5. 🎨 Tasarım Sistemi & UI Kuralları (Stitch Finance Hub)

- **Renkler:** `AppColors.onSurface` (#191C1E), `AppColors.secondary` (#006C49), `AppColors.surface` (#F7F9FB), `AppColors.surfaceContainerLowest` (#FFFFFF), `AppColors.error` (#BA1A1A).
- **Tipografi:** Başlıklarda `Inter` fontu, tutarlarda `formatCurrency` fonksiyonu.
- **Dil:** Türkçe arayüz ("İyi Günler 👋", "Gelir", "Gider", "Cüzdan", "Hesap Ekle").
- **Varsayılan Başlangıç:** Sıfır sahte veri kuralı! İlk açılışta sahte bakiye veya sahte hesap listelenmez (`0,00 ₺` ve şık Empty State gösterilir).
- **Taşma Engelleme (Overflow Prevention):** Row içi metinlerde daima `Expanded` veya `Flexible`, `maxLines: 1` ve `overflow: TextOverflow.ellipsis` kullanılır.

---

## 6. 🛠️ Faz 1'de Tamamlanan İşlemler Özeti

1. **Mock / Seed Veri Temizliği:** "Alex Mercer", sahte kredi kartları, sahte bakiye ve faturalar kaldırıldı. Empty State bileşenleri eklendi.
2. **Cüzdan Taşma Hatası Giderildi:** `_UpcomingPaymentTile` içindeki 15 piksellik sağ taşma `Flexible` ve `ellipsis` ile çözüldü.
3. **Cüzdan Hesap CRUD:** SQLite üzerinde `accounts` tablosu, `AccountRepository`, `accountsProvider` ve kullanıcı arayüzünde Hesap Ekleme/Düzenleme/Silme diyalogları tamamlandı.
4. **Abonelik Hesap Seçici:** Abonelik eklerken kullanıcının gerçek hesapları listeleniyor.
5. **Mükerrer Para Çekme Hatası Çözüldü:** `subscription_payments` tablosu ile `togglePaid` idempotant hale getirildi; ödenmediye çekildiğinde para hesaba ve sermayeye iade ediliyor.
6. **Üst Bar İkonları:** Banka ikonu -> Cüzdan sekmesi (0), Profil avatarı -> Ayarlar sekmesi (4) yönlendirmeleri aktif edildi.
7. **Statik Analiz:** `flutter analyze` 0 hata ve 0 uyarı ile temizlendi.

---

## 7. 🚀 Faz 2 & Faz 3: Kimlik Doğrulama, Kalıcı Veri & Gemini AI Vision

### 1. Kimlik Doğrulama & Profil Yönetimi (`lib/features/auth/`)
- **`authProvider` (`AuthNotifier`):**
  - Model: `UserProfile(name, email, profileImagePath, isLoggedIn, geminiApiKey)`.
  - Depolama: `SharedPreferences` ile kalıcı oturum ve profil saklama (`_kIsLoggedIn`, `_kUserName`, `_kUserEmail`, `_kProfileImage`, `_kGeminiApiKey`).
  - Google Girişi: `loginWithGoogle()` çökme korumalı (crash-proof fallback) yerel Google profili üretir.
  - Çıkış Yap: `logout()` oturum durumunu sıfırlar ve `LoginScreen`'e yönlendirir.
- **Profil Fotoğrafı:**
  - `image_picker` ile hem Kayıt ekranında hem Ayarlar / Profil Düzenleme ekranında galeriden veya kameradan seçim.
  - Avatar desteği: Fotoğraf yoksa ad-soyad baş harfleri (`initials`), fotoğraf varsa `Image.file(File(path))`.

### 2. Gemini AI Görsel Analiz Servisi (`lib/services/ai_vision_service.dart`)
- **Model Desteği:** `google_generative_ai` paketi üzerinden `gemini-1.5-flash`, `gemini-1.5-pro` ve `gemini-pro-vision` modelleri.
- **API Anahtarı Olmadan da Güvenli:** Kullanıcı API anahtarı girmediğinde çökmez, akıllı yerel analiz fallback'i ile kullanıcıya deneyim sunar.
- **Hesap Analizi (`analyzeAccountScreenshot`):** Banka ekran görüntüsünden Banka Adı, Hesap Adı, Hesap Türü ve Bakiyeyi JSON olarak çıkarır.
- **Gider Analizi (`analyzeExpenseScreenshot`):** SMS ekran görüntüsü, dekont, fatura veya fişten Başlık (Örn: Migros), Tutar, Kategori, Banka Adı, Tarih ve Not çıkarır.

### 3. Kullanıcı Arayüzü AI Entegrasyonları
- **Cüzdan Ekranı:** "Yeni Hesap Ekle" modalında **"📸 Ekran Görüntüsü ile Otomatik Ekle (AI)"** butonu ile otomatik form doldurma.
- **Gider Ekleme & Dashboard:** "Gider Ekle" modalında ve Dashboard hızlı aksiyonlar çubuğunda **"✨ Ekran Görüntüsünden Gider Okut (AI)"** butonu ile otomatik gider doldurma ve banka eşleştirme.
- **Ayarlar Ekranı:** **"Yapay Zeka (Gemini API) Ayarları"** kartı ve API anahtarı yönetim dialogu.

---

## 8. ⚡ Faz 4: Otomatik SMS Algılama, Android Home Widget, Akıllı Bildirimler, Bütçe Limitleri & Dil/Tema

### 1. Bütçe ve Harcama Limitleri (`CapitalState` & `CapitalNotifier`)
- **State Alanları:** `dailySpendingLimit` (varsayılan: `1000.0`), `monthlySpendingLimit` (varsayılan: `25000.0`).
- **Hesaplamalar:** `todayTotalExpense` (bugünün toplam gideri), `currentMonthTotalExpense` (bu ayın toplam gideri), `dailyLimitProgress`, `monthlyLimitProgress`.
- **Arayüz (`_BudgetLimitCard`):** Dashboard üzerinde 2 adet `LinearProgressIndicator` (yeşil -> %80 üzeri turuncu -> %100 üzeri kırmızı) ve doğrudan tıklandığında açılan hızlı limit düzenleme modalı (`_SpendingLimitsSheet`).
- **Ayarlar:** `settings_screen.dart` içinde "Harcama Limitleri (Günlük / Aylık)" yönetim kartı.

### 2. Otomatik Banka SMS Algılama ve Harcama Onaylama
- **Native Android Köprüsü:** Gradle 8+ uyumlu, harici bozuk kütüphaneler olmaksızın `MainActivity.kt` içinde `BroadcastReceiver(SMS_RECEIVED)` ve `MethodChannel("com.leitawallet/native_bridge")`.
- **Akıllı Çözümleyici (`lib/services/sms_expense_detector.dart`):** Türk bankaları SMS şablonları (Akbank, Garanti, İş Bankası, Ziraat, Yapı Kredi vb.), tutar ayrıştırma, üye işyeri temizleme ve otomatik kategori eşleme. Gemini API ile fallback AI çözümleme.
- **Parmak İzi & Mükerrerlik Koruması:** `_kProcessedSmsFingerprints` ile işlenen SMS'lerin tekrar sorulması engellenir.
- **Pano (Clipboard) Algılama:** Uygulama öne geldiğinde panodaki kopyalanmış banka SMS metinlerini yakalayıp kullanıcıya sorar.
- **Etkileşim Modalı (`lib/widgets/sms_expense_prompt_dialog.dart`):** `[Evet, Hemen İşle]`, `[Düzenle]`, `[Yoksay]` aksiyonları.
- **Test Simülatörü:** Dashboard, Ayarlar ve Gider Ekleme ekranlarında tek tıkla çalışan "Banka SMS Simülatörü".

### 3. Akıllı Sistem Bildirimleri (`lib/services/smart_notification_service.dart`)
- **Native Android Notification:** `NotificationManager` ve `NotificationChannel` üzerinden gerçek sistem bildirimleri (`showSystemNotification`).
- **Limit Uyarıları:** Harcama eklendiğinde %80 ve %100 eşikleri aşıldığında anlık sistem bildirimi.
- **Gün Sonu / Aylık Özet:** Günün harcama sayısı ve toplam giderini içeren bildirim mekanizması.

### 4. Android Ana Ekran Widget'ı (Home Screen Widget)
- **Native Android Bileşenleri:**
  - `LeitaWalletWidgetProvider.kt` (`AppWidgetProvider`)
  - `leita_wallet_widget.xml` (Kart görünümü, bakiye, günlük limit progress barı, aylık harcama)
  - `widget_background.xml` (Karanlık minimalist `#121826` yuvarlak hatlı tasarım)
  - `leita_wallet_widget_info.xml` (Widget meta verisi)
- **Senkronizasyon:** `FlutterSharedPreferences` üzerinden `flutter.widget_total_balance`, `flutter.widget_daily_spent`, `flutter.widget_monthly_spent` ve `flutter.widget_daily_percent` anahtarları her harcama/hesap hareketinde anında güncellenir.

### 5. Koyu/Açık Tema ve TR/EN Dil Desteği
- **State Provider (`lib/core/providers/settings_provider.dart`):** `settingsProvider` (`AppSettingsNotifier`), `themeMode` (`light`, `dark`, `system`) ve `language` (`tr`, `en`).
- **Yerelleştirme:** `AppStrings` (`lib/utils/app_strings.dart`) ile Türkçe ve İngilizce string haritası.
- **Ayarlar Ekranı:** Tema seçici modalı (`_ThemeSheet`) ve Dil seçici modalı (`_LanguageSheet`).

---

## 9. ☁️ Faz 5: Firebase Entegrasyonu & Cloud Firestore Hibrit Senkronizasyon

### 1. Firebase Mimarisi & Gradle Yapılandırması
- **Paketler:** `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`.
- **Root Gradle (`android/build.gradle.kts`):** `id("com.google.gms.google-services") version "4.4.2" apply false` eklendi.
- **App Gradle (`android/app/build.gradle.kts`):** `id("com.google.gms.google-services")` plugin'i uygulandı.
- **Başlangıç:** `lib/main.dart` içinde `await Firebase.initializeApp();` ile başlatıldı.

### 2. Gerçek Google & E-posta Kimlik Doğrulama (`lib/services/auth_service.dart`)
- **`FirebaseAuthService`:**
  - Gerçek Google Sign-In (`signInWithGoogle`) ve Firebase Auth credential eşleme.
  - E-posta & Şifre kaydı (`registerWithEmail`) ve girişi (`signInWithEmail`).
  - Çift yönlü çıkış (`signOut`): Hem Firebase Auth hem de GoogleSignIn oturumunu kapatır.
  - Şifre sıfırlama (`sendPasswordResetEmail`).
- **Offline-First Hibrit Entegrasyon (`auth_provider.dart`):**
  - Cihaz çevrimdışıyken veya Firebase bağlantı hatası oluştuğunda `SharedPreferences` yerel oturumu korunur ve uygulama anında açılır.
  - Firebase oturumu başarılı olduğunda `firebaseUid`, `displayName`, `email` profil state'ine ve yerel depolamaya aktarılır.
  - `UserProfile` modeline `firebaseUid` ve `isFirebaseLinked` alanları geriye dönük uyumlu (null-safe) olarak eklendi.

### 3. Cloud Firestore Hibrit Senkronizasyon Servisi (`lib/services/cloud_sync_service.dart`)
- **Veritabanı Yapısı:**
  - `users/{uid}/accounts/`: Kullanıcının banka, kredi kartı, nakit hesapları (id, name, type, balance, iban, isActive, createdAt, updatedAt).
  - `users/{uid}/transactions/`: Harcama ve gelir kayıtları (id, amount, category, date, note, isIncome, isImpulse, updatedAt).
  - `users/{uid}/settings/data`: Günlük/aylık limitler, tema modu, dil, Gemini API anahtarı.
- **İki Yönlü Eşitleme (`syncAll`):**
  - Yerel verileri (SQLite & SharedPreferences) Firestore'a yükler (`SetOptions(merge: true)`).
  - Buluttaki eksik hesap veya işlemleri yerel SQLite veritabanına ekler.
  - Arka planda sessiz senkronizasyon (Uygulama açılışında ve öne gelme lifecycle durumunda).
  - Senkronizasyon durumları (`CloudSyncStatus`): idle, syncing, success, offline, notLoggedIn, error.
  - Son senkronizasyon zamanı (`_kLastSyncKey`) `SharedPreferences` üzerinde ISO formatında kalıcı tutulur.

### 4. Ayarlar Ekranı Bulut Yönetim Arayüzü
- **Bulut Senkronizasyonu Kartı:** "Bulut & Veri Senkronizasyonu" başlığı altında `ListenableBuilder` ile anlık güncellenen durum göstergesi.
- **Durum Bilgisi:** "Son: 14.10.2026 18:05" veya "Henüz senkronize edilmedi", aktif bulut/çevrimdışı rozeti.
- **Manuel Eşitle Butonu:** "Şimdi Eşitle" butonu ile anında iki yönlü senkronizasyon, yükleme animasyonu ve sonuç SnackBar bildirimi.
- **Profil Kartı:** Kullanıcı Firebase ile bağlı olduğunda Profil kartında özel yeşil "Bulut" rozeti gösterilir.



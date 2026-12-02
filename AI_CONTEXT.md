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

---

## 10. 🛠️ Faz 6 (Kapsamlı Güncelleme — Aşama 1–6 Mimarisi)

1. **Aşama 1 — OCR, SMS & Diyalog Düzeltmeleri:**
   - `lib/services/ai_vision_service.dart`: Sahte `450.75 TL` fallback kaldırıldı; Gemini Vision + cihaz içi `google_mlkit_text_recognition` ve Türkçe tutar ayrıştırıcı bağlandı.
   - `lib/services/sms_expense_detector.dart` & `lib/widgets/sms_expense_prompt_dialog.dart`: Günlük deterministik deduplikasyon (test/simülasyon metinleri kalıcı engellenmez), atomik onay diyaloğu ve `accountsProvider` / `capitalProvider` eşzamanlılık güvenliği sağlandı.
2. **Aşama 2 — Minimalist Neobank Dashboard & 4x1 Android Widget:**
   - `lib/features/dashboard/presentation/dashboard_screen.dart` & `widgets/` (`dashboard_header.dart`, `hero_balance_card.dart`, `quick_actions_row.dart`, `budget_health_card.dart`, `smart_insight_pill.dart`, `upcoming_bills_preview.dart`, `recent_transactions_section.dart`, `ai_quick_entry_sheet.dart`): Canvas grafikleri ve tekrarlı kartlar temizlendi.
   - `LeitaWalletWidgetProvider.kt`, `leita_wallet_widget.xml`, `leita_wallet_widget_info.xml`, `MainActivity.kt`: 4x1 kompakt widget ve `+ Gelir`, `- Gider`, `Sesli/AI` deep-link aksiyonları eklendi.
3. **Aşama 3 — Hibrit Banka Çözümü (Ses, Bildirim Dinleyici, Kamera):**
   - `lib/services/voice_expense_service.dart` & `lib/widgets/voice_command_sheet.dart`: `speech_to_text` + Gemini / çevrimdışı Türkçe NLP ayrıştırıcı ile gider, gelir ve hesap oluşturma.
   - `BankNotificationListenerService.kt` & `MainActivity.kt`: Banka push bildirimlerini yakalayıp `onSmsReceived` ve `pending_bank_notification` üzerinden otomatik onay penceresi açar; Ayarlar ekranından izin yönetimi eklendi.
   - `ai_quick_entry_sheet.dart`: Doğrudan kamera ile fiş/POS slibi tarama (`ImageSource.camera`) eklendi.
4. **Aşama 4 — Biyometrik Kilit & Tuzlanmış SHA-256 PIN (`local_auth` + `crypto`):**
   - `lib/services/biometric_service.dart`, `security_lock_provider.dart`, `biometric_lock_screen.dart`, `MainActivity` (`FlutterFragmentActivity`): Tuzlanmış SHA-256 PIN (düz metin saklanmaz), parmak izi/yüz tanıma, Ayarlar entegrasyonu ve 10 saniye üzeri arka plan dönüş kilidi.
5. **Aşama 5 — Türkçe Unicode PDF, Excel (.xlsx) & CSV Raporlama:**
   - `lib/services/report_export_service.dart` & `lib/widgets/report_export_sheet.dart`: Paket içi `assets/fonts/roboto-{regular,bold}.ttf` ile A4 PDF, 2 sekmeli `.xlsx` ve UTF-8 BOM `.csv` dışa aktarım ve `share_plus` paylaşımı (`SettingsScreen` ve `AnalyticsScreen`).
6. **Aşama 6 — Release APK & ProGuard/R8:**
   - `android/app/proguard-rules.pro`, `android/build.gradle.kts` (`compileSdk = 36` uyumluluğu), `android/app/build.gradle.kts` (R8 minify + resource shrinking + yerel `key.properties` imzalama), `.gitignore` gizlilik kuralları (`.jks`, `key.properties`, `google-services.json` hariç tutulur).

---

## 11. ✨ v1.1 Güncellemesi (Aşama 1–5 Mimarisi)

1. **v1.1 Aşama 1 — Analiz Demo Verisi Temizliği & Hesap Geçmişi (`387381b`):**
   - `lib/features/analytics/presentation/analytics_screen.dart`: Sabit `18.450 ₺` demo verileri temizlendi; gerçek `capitalProvider` + `accountsProvider` hesaplamaları, önceki dönem karşılaştırması, 6 aylık gerçek trend ve boş durum kartı (`_AnalyticsEmptyState`) eklendi.
   - `lib/features/transactions/presentation/account_detail_screen.dart`: Hesap detayında gerçek işlemler ve `Tümü` butonunda Cüzdan `İşlem Geçmişi` sekmesine (`walletInitialSubTabProvider = 1`) yönlendirme bağlandı.
2. **v1.1 Aşama 2 — Gerçek Abonelik Hatırlatıcıları (`4bc356d`):**
   - `timezone` (`0.10.1`, `Europe/Istanbul`) + `lib/core/utils/notification_service.dart`: `computeNextReminderDate` ile ödeme gününden 1 gün önce saat `10:00` için Android `inexactAllowWhileIdle` modunda `zonedSchedule` planlama.
   - `lib/features/subscriptions/providers/subscriptions_provider.dart`: Ekleme, güncelleme, ödeme işaretleme/geri alma (`isPaidThisMonth`), hatırlatıcı aç/kapa (`SharedPreferences`: `sub_reminder_disabled_ids`) ve silme durumlarında otomatik planlama/iptal senkronizasyonu.
3. **v1.1 Aşama 3 — Cüzdan & Ayarlar Modülerleştirme + Dinamik Güvenlik Başlığı (`9089917`):**
   - `lib/features/transactions/presentation/widgets/{wallet_overview_cards,wallet_accounts_section,wallet_upcoming_section}.dart`: Cüzdan modüllere ayrıldı; `ValueKey` ve `360x780 @ TextScaler(1.25)` overflow koruması uygulandı.
   - `lib/features/settings/presentation/widgets/{settings_profile_banner,settings_tiles,settings_modals}.dart`: Ayarlar modüllere ayrıldı; `SettingsSecurityBanner` dinamik `securityLockProvider` (`biometricEnabled` / `pinEnabled && hasPin`) durumunu gösterir hale getirildi.
4. **v1.1 Aşama 4 — Tam Firestore Senkronizasyonu, Tombstone & Güvenlik Kuralları (`6341234`):**
   - `lib/services/cloud_sync_service.dart`: `users/{uid}/subscriptions` ve `users/{uid}/debts` iki yönlü eşitleme, tüm koleksiyonlarda `SharedPreferences` tombstone silme takibi (`markDeleted`, `getDeletedIds`, `isRemoteDeleted`) ve provider yenileme kancaları eklendi.
   - `firestore.rules`: Yalnızca sahip kullanıcı (`request.auth.uid == uid`) erişimi, şema/alan doğrulaması (tombstone `SetOptions(merge: true)` dahil) ve varsayılan red kuralları eklendi.
5. **v1.1 Aşama 5 — Hafif Split-ABI Release APK:**
   - `flutter build apk --release --split-per-abi` ile ARM64 telefon kurulumuna uygun **`app-arm64-v8a-release.apk` (48.5 MB)**, **`app-armeabi-v7a-release.apk` (42.7 MB)** ve **`app-x86_64-release.apk` (50.6 MB)** üretildi.

---

## 12. 🚀 v1.2 Otonom Gece Yükseltmesi (`autonomous/nightly-v1.2` -> `main`)

1. **Açılış Çökmesi Çözümü & Crash-Guard (`c59981c`):**
   - `android/app/proguard-rules.pro` içine `androidx.room.RoomDatabase { <init>(); }`, `androidx.work.**`, `androidx.work.impl.**`, `androidx.startup.**`, `tink` ve `flutter_local_notifications` kuralları eklendi (WorkManager `WorkDatabase_Impl` R8 çökmesi çözüldü).
   - `MainActivity.kt` Android 13/14 `RECEIVER_EXPORTED` bayrağı, `lib/core/utils/crash_log_service.dart` (`CrashLogService`) ve `main.dart` küresel `ErrorWidget.builder` + güvenli Firebase/Sync init koruması eklendi.
2. **Otomasyon, SMS 60+ & Çevrimdışı Kuyruk (`27c355b`):**
   - `lib/services/sms_expense_detector.dart` + `lib/widgets/sms_expense_prompt_dialog.dart`: 14+ Türk bankası için tek çekim, taksitli, iade ve FAST/EFT ayrıştırması (`test/sms_parser_test.dart`: 60 senaryo + mevcut 10 = 70 test).
   - `AndroidManifest.xml` + `MainActivity.kt` Android Share Sheet (`image/*`, `application/pdf`, `text/plain`), `AiVisionService` EXIF/kontrast ön işleme + PDF MIME, `lib/services/offline_receipt_queue_service.dart` (`OfflineReceiptQueueNotifier` + `connectivity_plus`) ve Dashboard `OfflineQueueBanner`.
3. **Finansal Zeka & Şifreli Güvenlik (`27c355b`):**
   - `lib/services/financial_intelligence_service.dart` + `financial_intelligence_cards.dart`: Tekrarlayan abonelik adayı, nakit yanma hızı + ay sonu tahmini, gece (`23:00–04:00`) dürtüsel analiz, 0–100 Sermaye Sağlık Skoru, etkileşimli What-If Tasarruf Simülatörü, anomali/zam dedektörü.
   - `MainActivity.kt` `FLAG_SECURE` (*Ekran Önizleme Koruması*), Ayarlar 1 dokunuşla `CrashLogService` kopyalama, `lib/services/encrypted_backup_service.dart` (PBKDF2-HMAC-SHA256 + AES-256-GCM `.leitabackup` *Birleştir / Üzerine Yaz*).
4. **Modülerleştirme, Mikro-Etkileşimler, Koyu Tema & Emülatör QA (`09bb444`, Faz 4):**
   - Büyük ekranların tümü 750 satır altına indirildi; `AddTransactionScreen` hızlı tutar çipleri & akıllı kategori önerisi; `WalletHistoryTab` tutar/dürtüsel çoklu filtre & kaydırarak silme; `AppTheme.darkTheme` cilası.
   - Android 34 emülatöründe (`leita_api34`) `integration_test/app_test.dart` (`360x640 dp`) ve 400 olaylı `adb shell monkey` stres testi (`0` çökme) geçirildi; `flutter analyze` `0` sorun, `175/175` birim/widget testi + Split-ABI **`app-arm64-v8a-release.apk` (49.46 MB)** doğrulandı.

---

## 13. 🎨 v1.3 Cila Sprinti (`autonomous/polish-v1.3` -> `main`)

1. **Varlık Temizliği & 17/17 Ekran Modülerleştirmesi (`<720` satır):**
   - Kullanılmayan `LeitaAppLogo.png` (671 KB) ve `LeitaWalletSplash.png` (1.175 KB) kaldırıldı (~1,85 MB APK tasarrufu).
   - Kalan 5 büyük ekran modülerleştirildi: `notifications_screen.dart` (345 satır), `loan_detail_screen.dart` (255 satır), `add_subscription_screen.dart` (393 satır), `login_screen.dart` (346 satır), `two_factor_setup_screen.dart` (316 satır). Projede tüm `*_screen.dart` dosyaları (17/17) artık `66–716` satır aralığındadır.
2. **Gerçek Koyu Tema (`AppThemeColors`) & WCAG Erişilebilirlik:**
   - `lib/core/theme/theme_colors.dart` (`extension AppThemeColors on BuildContext`) ve `AppColors.onWarningContainer` oluşturuldu; 5 ana sekme + `AiAdvisorScreen` tamamen tema adaptif hale getirildi.
   - `Semantics`, `MergeSemantics(Semantics(toggled: ...))`, `IconButton(tooltip:)`, `FloatingActionButton(tooltip:)`, `CustomSemanticsAction` ve ≥48dp dokunma alanı düzeltmeleri uygulandı.
3. **Derin QA Doğrulaması & APK Boyutları:**
   - `flutter analyze`: `No issues found!`, `flutter test`: **`181/181` geçti** (`test/features/v1_2_interactive_features_test.dart` dahil).
   - `integration_test/app_test.dart`: `emulator-5554` (`360x640 dp`) üzerinde Açık + Koyu temalarda 5 sekme + `Gider Ekle` (`+100 ₺`) akışı sıfır istisna ile geçti.
   - 500 olaylı `adb shell monkey` stres testi sıfır çökmeyle (`PID=10603`) tamamlandı; Split-ABI **`app-arm64-v8a-release.apk` (`47.72 MB`)**, `app-release.apk` (`112.92 MB`).

---

## 14. 🚀 v1.4 Evrim Sprinti (`autonomous/evolution-v1.4` -> `main`)

1. **23:00–04:00 Gece Dürtüsel Harcama Tutarlılığı (`1946f92`):**
   - `AppConstants.impulseStartHour = 23`, `impulseEndHour = 4`; `AppDateUtils.isImpulseHour` gece yarısı geçişini (`start > end` için `>= 23 || < 4`) destekler hale getirildi ve `WalletHistoryTab` doğrudan bu yardımcıyı kullanır (`date_utils_impulse_test.dart`).
2. **Tüm İkincil Ekranlar & Ortak Widget'larda %100 Koyu Mod (`53e8035`):**
   - İşlemler (ekleme/hesap/detay `14` dosya), Borç/Kredi/Abonelik ekleme (`13` dosya), Giriş/Biyometrik kilit, Bildirim Merkezi, Profil/2FA ve `lib/widgets/` ortak bileşenleri dahil toplam `52` dosya `AppThemeColors` tokenlarına geçirildi (`v1_4_dark_mode_and_features_test.dart`: `6/6` ekran `360x640` Koyu Mod geçti).
3. **Kategori Bazlı Aylık Bütçeler (`f0c1458`):**
   - `lib/features/analytics/providers/category_budget_provider.dart` (`categoryBudgetsProvider`, `categoryBudgetStatusesProvider`, `computeCategoryBudgetStatuses`), `lib/features/analytics/presentation/widgets/category_budgets_card.dart` ve `AnalyticsScreen` entegrasyonu; `%75` uyarı & `%100+` aşım rozetleri, `EncryptedBackupService.prefCategoryBudgets` şifreli yedek (`replace`/`merge`) kalıcılığı (`category_budgets_test.dart`).
4. **Toplu Banka SMS / Ekstre İçe Aktarıcı (`f0c1458`):**
   - `lib/services/bulk_sms_import_service.dart` (`parseBulkText`) ve `lib/widgets/bulk_sms_import_sheet.dart` (`AiQuickEntrySheet` içine `"Toplu SMS / Ekstre Yapıştır"` seçeneği): çoklu banka SMS'i + Türkçe ekstre satırlarını ayrıştırma, OTP/başlık filtreleme, tekilleştirme, panodan yapıştırma ve seçili işlemleri toplu kaydetme (`bulk_sms_import_service_test.dart`).
5. **Final Doğrulama & APK Boyutları:**
   - `flutter analyze`: `No issues found!`, `flutter test`: **`202/202` geçti**.
   - `integration_test/app_test.dart` (`emulator-5554`, `360x640 dp`): Açık + Koyu 5 sekme, `Kategori Bütçeleri` ve her iki modda `AddTransactionScreen` geçti (`29s`).
   - 500 olaylı `adb shell monkey` stres testi (`PID=11327`, 0 çökme); `app-release.apk`: **`113.49 MB`**, Split-ABI **`app-arm64-v8a-release.apk`: `47.91 MB`**.

---

## 15. ✨ v1.5 Görsel Sadeleştirme, Gerçek Veri & Derin QA (`autonomous/ux-simplify-v1.5` -> `main`)

1. **Arayüz Karmaşası & Çakışma Temizliği (`eb3ff5e`):**
   - `DashboardHeader`: mükerrer Cüzdan kısayolu kaldırıldı (selamlamaya +48px alan).
   - `TransactionsScreen`: FAB yalnızca `İşlem Geçmişi` sekmesine sınırlandı (`Genel Bakış`'taki `"Yönet"` butonu engellenmiyor); boş hesaplarda mükerrer `+ Hesap Ekle` gizlendi.
   - `WalletHistoryTab`: kategori filtreleri toggle ikonuna (`Icons.tune_rounded`) taşındı, mükerrer `Tümü` hapı kaldırıldı ve `🌙` yerine `Icons.nightlight_round` kullanıldı.
   - `SubscriptionsScreen` / `SubscriptionEmptyState` / `AddSubscriptionScreen` / `AddTransactionScreen`: ortalanmış boş durum, tek CTA, sade modal AppBar'ları.
   - `AnalyticsChartsSection` (`BurnRateCard`) bakiye 0 iken nötr `'VERİ YOK'` gösterir; `CategoryBudgetsCard` boşken mükerrer `'+ Limit Ekle'` butonunu gizler.
2. **Sahte Verilerden Arındırma:**
   - `NotificationsScreen`: sabit demo taksit/Spotify verileri yerine gerçek `capitalProvider`, `subscriptionsProvider`, `categoryBudgetStatusesProvider` ve `financialIntelligenceProvider` uyarıları + boş durum.
   - `SettingsScreen` & `ProfileSecurityScreen`: gerçek 2FA kalıcılığı (`security_two_factor_enabled`), varsayılan kapalı `Geliştirici & Tanılama Araçları`, tek gerçekçi `'Bu Cihaz (Android)'` oturumu.
3. **Final Doğrulama & APK Boyutları:**
   - `flutter analyze`: `No issues found!`, `flutter test`: **`205/205` geçti**.
   - `integration_test/deep_qa_click_all_test.dart` (`1/1`, 74s) + `app_test.dart` (`1/1`, 31s) `360x640 dp` emülatörde geçti; canlı Açık+Koyu AFTER ekran görüntüleri ve 500 olaylı `monkey` (`PID=13921`, 0 çökme) doğrulandı.
   - `app-release.apk`: **`113.45 MB`**, Split-ABI **`app-arm64-v8a-release.apk`: `47.91 MB`**.

---

## 16. 🚀 v2.0 Kapsamlı Yenileme (`autonomous/v2.0-overhaul` -> `main`)

1. **Çoklu Hesap Veri İzolasyonu & Gerçek Google Sign-In (`auth_service.dart`, `auth_provider.dart`, `app_database.dart`, `database_provider.dart`):**
   - `GoogleSignInResult` / `GoogleAuthActionResult` ile hata/iptalde sahte `user.google@gmail.com` fallback'i tamamen kaldırıldı.
   - `UserProfile.storageScopeKey` (`u_<16-hex-sha256>`) ve `leita_wallet_<scopeKey>.sqlite` ile her hesap izole SQLite + kapsamlı `SharedPreferences` kullanır (`multi_account_isolation_test.dart`).
2. **Üst `AppToast`, Tema Düzeltmeleri & Bildirim İkonu (`app_toast.dart`, `leita_design_system.dart`, `ic_stat_leita.xml`):**
   - `AccountDetailScreen._showToast` (`OverlayEntry.remove` çökmesi) kaldırıldı; tüm bildirimler `Ticker`-tabanlı üst `AppToast` bileşenine taşındı.
   - `LeitaPageAppBar`, `LeitaHeroCard`, tüm sekmelerde senkronize `AppProfileAvatarButton`, Koyu Mod `"Para Ekle"` (`#059669`), `BudgetHealthCard` doğru limit kontrolü ve tek renk beyaz `@drawable/ic_stat_leita` bildirim ikonu uygulandı.
3. **Sesli Komut, Hesap Detayı, Gerçek Ayarlar, Şifreli Yedek, Renkli Abonelikler & 4x2 Widget:**
   - `VoiceExpenseService` Türkçe banka/ek ayrıştırması + `VoiceCommandMode.addAccount`; `AccountDetailScreen` sahte alan temizliği & gerçek ekstre PDF; `SettingsScreen` / `ProfileSecurityScreen` sahte toggle temizliği & `Isolate.run` `.leitabackup`; `SubscriptionBrandCatalog` (18 marka + özel ikon/renk + `subscription_meta` migrasyonu); modernize edilmiş 4x2 Android Ana Ekran Widget'ı.
   - Doğrulama: `flutter analyze` `No issues found!`, **`216/216`** birim/widget testi, `emulator-5554` (`360x640 dp`) `app_test` + `deep_qa_click_all_test` + 500 olaylı `monkey` (0 FATAL/ANR), `app-release.apk` (`118.8 MB`), `app-arm64-v8a-release.apk` (`47.8 MB`).






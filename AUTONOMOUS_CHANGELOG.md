# 🤖 LeitaWalleT — Otonom Gece Geliştirme Günlüğü (`AUTONOMOUS_CHANGELOG.md`)

> **Dal:** `autonomous/nightly-v1.2`  
> **Başlangıç:** `2026-12-02`

---

## Faz 1: Emülatör Kurulumu & Release APK Açılış Çökmesi Çözümü
- **Emülatör Ortamı:** `WHPX(10.0.26300)` doğrulandı; `system-images;android-34;google_apis;x86_64` imajı ve `leita_api34` AVD kuruldu, `emulator-5554` başarıyla başlatıldı.
- **Kök Neden Tespiti (`adb logcat`):** Release derlemesinde R8 shrinker'ın reflection ile yüklenen `androidx.work.impl.WorkDatabase` / `WorkDatabase_Impl.<init>()` sınıfını silmesi (`Unable to get provider androidx.startup.InitializationProvider ... Failed to create an instance of androidx.work.impl.WorkDatabase`) açılışta anında çökmeye neden oluyordu.
- **Çözüm (`android/app/proguard-rules.pro`):** `RoomDatabase` alt sınıfları (`<init>()`), `androidx.work.**`, `androidx.work.impl.**`, `androidx.room.**`, `androidx.sqlite.db.**`, `androidx.startup.**`, `androidx.fragment/appcompat/lifecycle`, `tink` ve `flutter_local_notifications` üyeleri için koruma kuralları eklendi.
- **Android 14 & Başlatma Sertleştirme (`MainActivity.kt`, `lib/main.dart`, `lib/core/utils/crash_log_service.dart`):**
  - `registerReceiver(smsReceiver, filter)` Android 13+ için `Context.RECEIVER_EXPORTED` bayrağıyla güncellendi.
  - `Firebase.initializeApp()` ve `CloudSyncService.instance.init()` çağrıları `try/catch` korumasına alındı.
  - Küresel `CrashLogService` (`FlutterError.onError` + `PlatformDispatcher.instance.onError` yerel günlüğü) eklendi.
- **Doğrulama:** `app-release.apk` (`112.8 MB`) emülatöre kurulup başlatıldı; `PID=6587` kararlı çalıştı, `AndroidRuntime` / `flutter` çökmesi **0**, ekran görüntüsü doğrulandı.

---

## Faz 2: Çekirdek Özellikler, Akıllı Otomasyon, Finansal Zeka & Güvenlik
- **Türkçe Banka SMS / Bildirim Ayrıştırıcı (`sms_expense_detector.dart`, `sms_expense_prompt_dialog.dart`, `test/sms_parser_test.dart`):** Ziraat, Garanti BBVA, İş Bankası, Yapı Kredi, Akbank, Enpara, Papara, QNB, VakıfBank, Halkbank, DenizBank, TEB, Kuveyt Türk ve Tosla için tek çekim, taksitli (`installmentInfo`), iade/iptal (`isRefund`) ve gelen/giden FAST/EFT/Havale (`isIncome`, `transactionKind`) ayrıştırması eklendi; OTP/kampanya engellemesi güçlendirildi (`60` yeni senaryo + `10` mevcut SMS testi geçti).
- **Android Share Sheet, OCR Ön İşleme & Çevrimdışı Fiş Kuyruğu (`AndroidManifest.xml`, `MainActivity.kt`, `ai_vision_service.dart`, `offline_receipt_queue_service.dart`, `offline_queue_banner.dart`, `main.dart`):**
  - WhatsApp/banka uygulamalarından paylaşılan görsel, PDF (`application/pdf`) ve metinler doğrudan yakalanır; düşük ışıkta EXIF doğrultma + boyutlandırma + kontrast artırma ön işlemesinden geçirilir.
  - İnternet yokken paylaşılan fişler `OfflineReceiptQueueNotifier` içinde yerel kuyruğa alınır, bağlantı geldiğinde otomatik Gemini/OCR analizine gönderilir ve Dashboard'da `OfflineQueueBanner` ile görünür (`test/services/offline_receipt_queue_test.dart`: `3/3`).
- **Finansal Zeka Motoru & Analiz Kartları (`financial_intelligence_service.dart`, `financial_intelligence_cards.dart`):**
  - Tekrarlayan abonelik/fatura aday dedektörü, nakit yanma hızı + ay sonu bakiye tahmini, `23:00–04:00` gece dürtüsel harcama analizi, **0–100 Sermaye Sağlık Skoru**, etkileşimli **What-If Tasarruf Simülatörü** (`3 aylık` ve `1 yıllık` birikim), anomali & abonelik fiyat artışı uyarıları eklendi (`17/17` test geçti).
- **Ekran Önizleme Koruması & Şifreli Yedek (`MainActivity.kt`, `encrypted_backup_service.dart`, `settings_encrypted_backup_modal.dart`, `settings_screen.dart`):**
  - Ayarlar'a `FLAG_SECURE` (*Ekran Önizleme Koruması*) anahtarı ve 1 dokunuşla **Hata Günlüğü (Crash-Guard)** kopyalama eklendi (`crash_log_service_test.dart`: `7/7`).
  - Parola tabanlı PBKDF2-HMAC-SHA256 + AES-256-GCM `.leitabackup` şifreli dışa aktarma ve *Birleştir / Üzerine Yaz* geri yükleme sistemi eklendi (`11/11` test geçti).
- **Genel Doğrulama:** `flutter analyze` -> `No issues found!`, tüm test paketi -> **172/172 geçti**.

---

## Faz 3: UI/UX Mikro-Etkileşimler, Gelişmiş Arama/Filtre & <800 Satır Modülerleştirme
- **Hızlı İşlem Mikro-Etkileşimleri (`add_transaction_screen.dart` -> 518 satır & `widgets/add_tx_*.dart`):**
  - Animasyonlu hızlı tutar çipleri (`+50 ₺`, `+100 ₺`, `+250 ₺`, `+500 ₺`) + dokunsal geri bildirim (`HapticFeedback.selectionClick`) eklendi.
  - Not/iş yeri yazılırken çalışan akıllı kategori önerisi (`suggestCategoryForNote` + `Akıllı Seçim` rozeti) eklendi.
- **Gelişmiş İşlem Geçmişi Arama, Çoklu Filtre & Kaydırarak Silme (`transactions_screen.dart` -> 168 satır & `wallet_history_tab.dart`):**
  - Hızlı tutar filtresi (`Tümü`, `500₺+`, `2.000₺+`), `🌙 Dürtüsel` filtresi, `Dismissible` kaydırarak silme ve modern filtre sıfırlama boş durumu eklendi.
- **Büyük Ekran Modülerleştirmesi (<750 satır hedefi):**
  - `analytics_screen.dart` (1.460 → **464** satır), `subscriptions_screen.dart` (977 → **120** satır), `debts_screen.dart` (1.027 → **156** satır), `account_detail_screen.dart` (1.563 → **379** satır), `transaction_detail_screen.dart` (2.022 → **466** satır), `settings_screen.dart` (987 → **709** satır), `profile_security_screen.dart` (2.131 → **306** satır).

---

## Faz 4: Emülatör Integration Testi, Monkey Stres Testi, Koyu Tema & 3 Soruluk Evrim Döngüsü
- **Emülatör `integration_test` (`integration_test/app_test.dart`):** `leita_api34` (`emulator-5554`) üzerinde `360x640 dp` küçültülmüş ekran boyutunda 5 ana sekme (`Cüzdan`, `Abonelik`, `Analiz`, `Ayarlar`, `Ana Sayfa`) uçtan uca taşmasız ve hatasız gezildi (**+1: All tests passed!**).
- **3 Soruluk QA Evrim Döngüsü Kazanımları (`dark_theme_and_edge_cases_test.dart`):**
  1. *Kısayol / Otomasyon:* `lib/main.dart` içine küresel `ErrorWidget.builder` Crash-Guard kurtarma görünümü eklendi; görünüm hataları kırmızı ekran yerine kullanıcı dostu kart gösterir ve `CrashLogService`'e kaydeder.
  2. *Arayüz / Koyu Tema:* `AppTheme.darkTheme` Material 3 renk şeması, yüksek kontrastlı kart/giriş yüzeyleri ve `NavigationBarThemeData` ile güncellendi; `360x640` koyu tema testinden geçti.
  3. *Uç Senaryo Dayanıklılığı:* `CalculationUtils.formatCurrency` içine `NaN` / `Infinity` koruması eklendi; aşırı uzun metinler, sıfır bakiye ve bozuk `.leitabackup` JSON reddi testlendi (**3/3 geçti**).
- **Release APK & Monkey Stres Testi:**
  - `flutter build apk --release` (`app-release.apk`: **114.53 MB**) ve `flutter build apk --release --split-per-abi` (`app-arm64-v8a-release.apk`: **49.46 MB**, `app-armeabi-v7a-release.apk`: **43.65 MB**, `app-x86_64-release.apk`: **51.5 MB**) üretildi.
  - Emülatörde `adb install -r` ile kurulan `app-release.apk` üzerine 400 olaylı `adb shell monkey` stres testi (`--pct-touch 45 --pct-motion 30 --pct-nav 15`) uygulandı: süreç (`PID=7458`) hayatta kaldı, `logcat` çökme sayısı **0**.
- **Final Kalite Kapısı:** `flutter analyze` → `No issues found!`, `flutter test` → **175/175 geçti**.

---

## Faz 5 (v1.3 Cila & Derin QA Sprinti): Gerçek Koyu Tema, A11y, Tam Modülerleştirme & Varlık Temizliği
- **Dal:** `autonomous/polish-v1.3` -> `main`
- **Kullanılmayan Varlık Temizliği (~1,85 MB APK Kazancı):** `LeitaAppLogo.png` (671 KB) ve `LeitaWalletSplash.png` (1.175 KB) referansları doğrulandı ve projeden kaldırıldı.
- **Kalan 5 Büyük Ekran Modülerleştirildi (17/17 ekran <720 satır):**
  - `notifications_screen.dart` (2.114 → **345** satır) + `widgets/notifications_*.dart`
  - `loan_detail_screen.dart` (1.603 → **255** satır) + `widgets/loan_detail_*.dart`
  - `add_subscription_screen.dart` (1.600 → **393** satır) + `widgets/add_sub_*.dart`
  - `login_screen.dart` (1.275 → **346** satır) + `widgets/login_*.dart`
  - `two_factor_setup_screen.dart` (962 → **316** satır) + `widgets/two_factor_*.dart`
- **Gerçek Tema Uyumlu Koyu Mod (`lib/core/theme/theme_colors.dart` & 5 Ana Sekme + AI Asistan):**
  - `AppThemeColors` (`BuildContext` uzantısı: `bgPrimary`, `surfaceCard`, `surfaceElevated`, `borderSubtle`, `textPrimary`, `textSecondary`, `textMuted`, `accentGreen`, `accentRed`, `warningSurface` vb.) ve `AppColors.onWarningContainer` eklendi.
  - `AiAdvisorScreen`, Dashboard, Cüzdan/İşlemler, Abonelikler, Analiz ve Ayarlar ekranları ile alt bileşenlerindeki tüm sabit açık tema renkleri (`AppColors.background`, `surfaceContainerLowest`, `Colors.white` vb.) gerçek Açık/Koyu tema tokenlarına geçirildi.
- **WCAG / Erişilebilirlik İyileştirmeleri (`flutter_a11y_agent` Top-10):**
  - Etkileşimli alanlar için `Semantics` / `MergeSemantics(Semantics(toggled: ...))` geçiş anahtarları, `IconButton(tooltip: 'Profil ve Güvenlik')`, `FloatingActionButton(tooltip: 'Yeni İşlem Ekle')`, `CustomSemanticsAction(label: 'İşlemi sil')` ve ≥48dp dokunma hedefleri eklendi.
- **Genişletilmiş Test & Emülatör Doğrulaması:**
  - `test/features/v1_2_interactive_features_test.dart`: `OfflineQueueBanner`, `AddTransactionScreen` hızlı tutar & akıllı kategori önerisi, `WalletHistoryTab` filtreleme & kaydırarak silme, `FinancialIntelligenceSection` What-If kaydırıcısı, `AiAdvisorScreen` Açık/Koyu 360x640 render ve `labeledTapTargetGuideline` testleri eklendi (**181/181** toplam birim/widget testi geçti).
  - `integration_test/app_test.dart`: `emulator-5554` (`360x640 dp`) üzerinde Açık + Koyu temalarda 5 ana sekme ve `Gider Ekle` (`+100 ₺`) akışı sıfır istisna ile geçti.
  - **500 Olaylı Monkey Stres Testi:** `app-release.apk` temiz kurulum sonrası 500 olay (`PID=10603`) hayatta kaldı, `logcat` hata/çökme **0**.
  - **Güncel APK Boyutları:** `app-release.apk`: **112.92 MB** (114.53 MB'tan düştü), `app-arm64-v8a-release.apk`: **47.72 MB** (49.46 MB'tan düştü), `app-armeabi-v7a-release.apk`: **41.90 MB**, `app-x86_64-release.apk`: **49.76 MB**.

---

## Faz 6 (v1.4 Evrim Sprinti): 23:00–04:00 Tutarlılık, %100 İkincil Ekran Koyu Modu, Kategori Bütçeleri & Toplu SMS/Ekstre İçe Aktarma
- **Dal:** `autonomous/evolution-v1.4` -> `main`
- **23:00–04:00 Gece Dürtüsel Harcama Birleştirmesi (`1946f92`):**
  - `AppConstants.impulseStartHour = 23`, `impulseEndHour = 4`; `AppDateUtils.isImpulseHour` gece yarısı geçişini (`start > end` için `>= 23 || < 4`) doğru hesaplar hale getirildi; `WalletHistoryTab` doğrudan `AppDateUtils.isImpulseHour` kullanır.
  - `test/core/date_utils_impulse_test.dart` (`2/2`) eklendi.
- **Tüm İkincil Ekranlar, Modallar & Ortak Widget'larda %100 Koyu Mod (`53e8035`, `52` dosya):**
  - İşlem ekleme/detay/hesap detayı (`14` dosya), Borçlar/Kredi detayı/Abonelik ekleme (`13` dosya), Giriş/Biyometrik kilit, Bildirim Merkezi/AI Hızlı Giriş, Profil & Güvenlik/2FA ve `lib/widgets/` ortak diyalog/export bileşenleri (`25` dosya) tamamen `AppThemeColors` (`context.*`) tokenlarına geçirildi.
- **Kategori Bazlı Aylık Bütçeler & Aşım Uyarıları (`f0c1458`):**
  - `lib/features/analytics/providers/category_budget_provider.dart` (`CategoryBudgetNotifier`, `categoryBudgetsProvider`, `categoryBudgetStatusesProvider`, `computeCategoryBudgetStatuses`): `SharedPreferences` + `EncryptedBackupService.prefCategoryBudgets` şifreli yedek (`replace`/`merge`) desteği; esnek kategori eşleştirme ve `%75` uyarı / `%100+` aşım seviyeleri.
  - `lib/features/analytics/presentation/widgets/category_budgets_card.dart` & `AnalyticsScreen`: Analiz ekranında Açık/Koyu uyumlu `360x640` taşmasız ilerleme çubukları, boş durum CTA'sı ve dokunarak limit ekle/düzenle/kaldır alt penceresi (`category_budgets_test.dart`).
- **Toplu Banka SMS / Ekstre İçe Aktarıcı (`f0c1458`):**
  - `lib/services/bulk_sms_import_service.dart` & `lib/widgets/bulk_sms_import_sheet.dart`: Çoklu banka SMS'i ve Türkçe ekstre satırlarını (`DD.MM.YYYY +/-tutar`) tek seferde ayrıştırıp OTP/başlıkları eleyen, tekilleştiren, panodan yapıştırma + onay listesiyle toplu işleyen araç (`AiQuickEntrySheet` içine `"Toplu SMS / Ekstre Yapıştır"` olarak eklendi, `bulk_sms_import_service_test.dart`).
- **Genişletilmiş Koyu Mod QA, Emülatör & Stres Testleri (`3db5dd1`):**
  - `test/features/v1_4_dark_mode_and_features_test.dart` (`6/6` ikincil ekran `360x640` Koyu Mod): toplam **202/202** birim/widget testi geçti, `flutter analyze` `No issues found!`.
  - `integration_test/app_test.dart`: `emulator-5554` (`360x640 dp`) üzerinde Açık + Koyu temalarda 5 sekme, `Analiz -> Kategori Bütçeleri` ve hem Koyu hem Açık modda `AddTransactionScreen` (`+100 ₺`) akışı sıfır istisna ile geçti (`29s`).
  - **500 Olaylı Monkey Stres Testi:** Güncel `app-release.apk` (`113.49 MB`) üzerinde `PID=11327` hayatta kaldı, `logcat` hata/çökme **0**.
  - **Güncel APK Boyutları:** `app-release.apk`: **113.49 MB**, `app-arm64-v8a-release.apk`: **47.91 MB**, `app-armeabi-v7a-release.apk`: **42.11 MB**, `app-x86_64-release.apk`: **49.95 MB**.

---

## Faz 7 (v1.5 Görsel Sadeleştirme, Gerçek Veri Temizliği & Her Yere Tıkla Derin QA Sprinti)
- **Dal:** `autonomous/ux-simplify-v1.5` -> `main`
- **Görsel Sadeleştirme & Yerleşim Düzeltmeleri (`eb3ff5e`, `7a58341`):**
  - **Dashboard Üst Başlık (`dashboard_header.dart`):** Mükerrer Cüzdan kısayol ikonu kaldırılarak selamlama ve `"Finansal durumunuz kontrol altında."` alt başlığına +48px nefes alanı sağlandı.
  - **Cüzdan & Borçlar (`transactions_screen.dart`, `wallet_accounts_section.dart`):** FAB artık yalnızca `İşlem Geçmişi` sekmesinde gösteriliyor; `Genel Bakış` sekmesinde alttaki `"Borçlar ve Taksitler -> Yönet"` butonunu kapatma hatası giderildi. Boş hesap durumunda mükerrer `+ Hesap Ekle` butonu gizlendi.
  - **Cüzdan Geçmişi Filtreleri (`wallet_history_tab.dart`):** 4 satırlık filtre yığını progressive disclosure ile sadeleştirildi (Arama + kategori filtre toggle ikonu `Icons.tune_rounded`, Segment bar, ve çift `'Tümü'` hapı olmadan açılır/kapanır `500₺+ | 2.000₺+ | Dürtüsel` vektörel ay ikonlu çip şeridi).
  - **Abonelikler (`subscriptions_screen.dart`, `subscription_cards.dart`, `add_subscription_screen.dart`):** `SubscriptionEmptyState` yatayda ortalandı, boş durumda çift koyu ekleme butonu kaldırıldı (`+ İlk Aboneliğini Ekle` tek bırakıldı), tam ekran modal AppBar'ındaki gereksiz profil ikonu temizlendi.
  - **Yeni İşlem (`add_transaction_screen.dart`):** AppBar'daki mükerrer mikrofon ve gereksiz profil ikonu kaldırıldı.
  - **Analiz (`analytics_charts_section.dart`, `category_budgets_card.dart`):** Bakiye `0` iken yanıltıcı parlak yeşil `'GÜVENLİ'` etiketi yerine nötr `'VERİ YOK'` rozeti; boş kategori bütçelerinde header'daki mükerrer `'+ Limit Ekle'` kaldırıldı.
- **Sahte Demo Verilerinin Tam Temizliği (`eb3ff5e`, `7a58341`):**
  - **Bildirim Merkezi (`notifications_screen.dart`, `notifications_cards.dart`):** Sahte `"Garanti BBVA 33. taksit ₺18.240,00"`, `"Spotify ₺89,99"` ve sabit `3500/3740` verileri tamamen kaldırıldı; ekran `capitalProvider`, `subscriptionsProvider`, `categoryBudgetStatusesProvider` ve `financialIntelligenceProvider` ile gerçek bildirim üreten `ConsumerStatefulWidget` haline getirildi ve `360dp` başlık/buton etiketleri kısaltıldı (`'Bildirimler'`, `'Harcamalar'`).
  - **Ayarlar & Profil Güvenliği (`settings_screen.dart`, `two_factor_setup_screen.dart`, `profile_security_screen.dart`):** AppBar'daki mükerrer profil ikonu kaldırıldı; 2FA durumu `SharedPreferences` (`security_two_factor_enabled`) üzerinden gerçekçi okunur (`Kapalı — Kurulum için dokunun`); geliştirici test araçları varsayılan kapalı `'Geliştirici & Tanılama Araçları'` kartına alındı; sahte `'iPhone 15 Pro'` / `'MacBook Pro 16"'` cihazları gerçekçi tek `'Bu Cihaz (Android)'` oturumuyla değiştirildi.
- **Her Yere Tıkla Derin QA & Canlı Görsel İnceleme:**
  - `flutter analyze` → `No issues found!`, `flutter test` → **`205/205` geçti**.
  - [deep_qa_click_all_test.dart](file:///c:/Users/muham/OneDrive/Desktop/PROJELER/LeitaWalleT/LeitaWalletApp/integration_test/deep_qa_click_all_test.dart) (`1/1`, 74s) + `app_test.dart` (`1/1`, 31s) `emulator-5554` üzerinde `360x640 dp` çözünürlükte tüm sekmeleri, modalları, toplu SMS içe aktarıcıyı, kategori bütçelerini, engelsiz `Yönet -> Borçlar` akışını ve Açık/Koyu geçişlerini hatasız geçti.
  - Gerçek `app-release.apk` üzerinden Açık + Koyu Mod **"SONRA (AFTER)"** ekran görüntüleri incelenerek tüm görsel sadeleştirmeler doğrulandı.
  - **500 Olaylı Monkey Stres Testi:** Güncel `app-release.apk` (`113.45 MB`) üzerinde `PID=13921` hayatta kaldı, `logcat` hata/çökme **0**.
  - **Güncel APK Boyutları:** `app-release.apk`: **113.45 MB**, `app-arm64-v8a-release.apk`: **47.91 MB**, `app-armeabi-v7a-release.apk`: **42.06 MB**, `app-x86_64-release.apk`: **49.95 MB**.

---

## Faz 8 (v2.0 Kapsamlı Yenileme: Çoklu Hesap DB İzolasyonu, `AppToast`, Gerçekçi Ayarlar, Renkli Abonelikler & Modern 4x2 Widget)
- **Dal:** `autonomous/v2.0-overhaul` -> `main`
- **Üst Toast Sistemi & `OverlayEntry.remove` Çökme Çözümü (`app_toast.dart`, `account_detail_screen.dart`):**
  - `AccountDetailScreen._showToast` içindeki `OverlayEntry.remove()` null-check çökmesi kalıcı olarak giderildi; tüm ekranlardaki alt SnackBar bildirimleri `TickerProviderStateMixin` tabanlı (`Timer` kullanmayan, `mounted` korumalı) üst `AppToast` (`showSuccess`, `showError`, `showWarning`, `showInfo`) ile değiştirildi.
- **Google Oturum Düzeltmesi & Kullanıcı Başına SQLite/Tercih İzolasyonu (`auth_service.dart`, `auth_provider.dart`, `app_database.dart`, `database_provider.dart`):**
  - Google Sign-In hata/iptal durumunda sahte `user.google@gmail.com` hesabına düşme hatası kaldırıldı (`GoogleSignInResult` / `GoogleAuthActionResult`).
  - `UserProfile.storageScopeKey` (`u_<16-hex-sha256>`) eklendi; her kullanıcı için ayrı `leita_wallet_<scopeKey>.sqlite` veritabanı ve kapsamlı `SharedPreferences` anahtarları kullanılarak hesap değişiminde veri sızıntısı önlendi (`multi_account_isolation_test.dart`).
- **Tasarım Sistemi, Profil Avatar Senkronizasyonu & Koyu Tema Düzeltmeleri (`leita_design_system.dart`, `app_profile_avatar_button.dart`, `quick_actions_row.dart`, `budget_health_card.dart`):**
  - `LeitaPageAppBar`, `LeitaHeroCard` ve senkronize `AppProfileAvatarButton` tüm 5 ana sekmeye ve `AccountDetailScreen`'e uygulandı.
  - Koyu temadaki beyaz kalan `"Para Ekle"` butonu `#059669` zümrüt yeşiline geçirildi.
  - `BudgetHealthCard` ve `CapitalState.isOverBudgetToday` limit aşılmadığında veya sermaye `0` iken yanlışlıkla `"Limit Aşıldı"` göstermeyecek şekilde düzeltildi (`budget_health_card_test.dart`).
- **Bildirim İkonu, Sesli Komut & Hesap Detayı Temizliği (`ic_stat_leita.xml`, `voice_expense_service.dart`, `account_detail_*.dart`):**
  - Android bildirim küçük ikonu tek renk beyaz vektörel `@drawable/ic_stat_leita` + `#006D43` vurgu rengine geçirildi; `notifications_enabled` tercihi zamanlama dahil her noktada dikkate alınıyor.
  - `VoiceExpenseService`: genişletilmiş Türkçe banka sözlüğü, `matchKnownAccount`, eklerle niyet ayrıştırma (mevcut hesaba ekleme/düşme vs `VoiceCommandMode.addAccount` ile sesli hesap ekleme) (`voice_expense_service_v2_test.dart`).
  - `AccountDetailScreen`: sahte `ŞUBE`/`HESAP NO`/`Kartı Kilitle` alanları kaldırıldı; dinamik `IBAN NUMARASI` / `KART NUMARASI` etiketlemesi, gerçek bakiye güncelleme ve canlı aylık ekstre PDF dışa aktarımı bağlandı.
- **Sahte Güvenlik/Yedek Temizliği, Gerçek Şifreli Yedek & Renkli Abonelikler (`settings_*.dart`, `profile_security_*.dart`, `encrypted_backup_service.dart`, `subscription_brand_catalog.dart`):**
  - Sahte 2FA/cihaz oturumu/SMS anahtarları ve pano CSV yer tutucusu kaldırıldı; Bulut Senkronizasyonu için anlaşılır `'Bağlan'` akışı, Geliştirici araçları altında opsiyonel Gemini API anahtarı ve `Isolate.run` üzerinde çalışan PBKDF2/AES `.leitabackup` şifreli yedekleme sağlandı (`encrypted_backup_service_test.dart`: `11/11`).
  - 18 marka ön ayarlı (`YouTube`, `Spotify`, `Claude`, `Vodafone` vb.) + özel ikon ve renk seçicili renkli abonelikler (`subscription_meta` tablosu `icon_key`/`color_hex` migrasyonu, `subscription_brand_catalog_test.dart`).
- **Modernize Edilmiş Android 4x2 Ana Ekran Widget'ı (`leita_wallet_widget.xml`, `LeitaWalletWidgetProvider.kt`):**
  - Material 3 / neobank düzeninde 4x2 widget ve hızlı işlem kısayolları eklendi.
- **Doğrulama & Çıktılar:**
  - `flutter analyze`: `No issues found!`, `flutter test`: **`216/216` geçti**.
  - Emülatör (`emulator-5554`, `360x640 dp`): `app_test.dart` (`1/1`, 29s) + `deep_qa_click_all_test.dart` (`1/1`, 1m15s) + **500 olaylı `monkey` (0 FATAL/ANR)**.
  - **APK Boyutları:** `app-release.apk` (`118.8 MB`), `app-arm64-v8a-release.apk` (`47.8 MB` / `50.17 MB`), `app-armeabi-v7a-release.apk` (`42.0 MB`), `app-x86_64-release.apk` (`49.9 MB`).






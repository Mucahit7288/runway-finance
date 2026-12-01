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




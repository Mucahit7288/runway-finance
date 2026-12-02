# LeitaWalletApp — Canlı İlerleme ve Durum Takip Dokümanı

> **Proje:** LeitaWalletApp  
> **Çalışma Dizini:** `c:\Users\muham\OneDrive\Desktop\PROJELER\LeitaWalleT\LeitaWalletApp`  
> **Git Remote / Branch:** `https://github.com/Mucahit7288/LeitaWalletApp` (`main`)  
> **Başlangıç Referans Commit:** `e57b55d` (`fix(wallet): resolve 15px RenderFlex overflow in upcoming payments header row`)  
> **Son Güncelleme (UTC):** `2026-12-02T13:15Z`  
> **Genel Durum:** 🟢 v1.0–v1.5 ve **v2.0 Kapsamlı Yenileme (DB İzolasyonu, `AppToast`, Gerçekçi Ayarlar, Renkli Abonelikler, Sesli Hesap & 4x2 Widget)** Tamamlandı & `main` Dalına Birleştirildi (`216/216` test, `analyze` 0, Emülatör `360x640` `deep_qa_click_all` + `app_test` + 500 olaylı `monkey` 0 çökme, Split-ABI ARM64 APK `47.8 MB`)

---

## 📋 Aşama Durumu

> Durum İşaretleri: `[x]` Bitti · `[-]` Devam Ediyor · `[ ]` Sırada

- `[x]` **Aşama 0: Kod Tabanı Keşfi & PROGRESS.md Kurulumu**
  - `PROGRESS.md` oluşturuldu; mevcut mimari, `AI_CONTEXT.md`, `pubspec.yaml`, Android yapılandırması ve hedef dosyalar incelendi.
- `[x]` **Aşama 1: Kritik Hata Düzeltmeleri**
  - `lib/services/ai_vision_service.dart`: Sabit `450.75 TL` / `14500.50` sahte fallback kaldırıldı; Gemini Vision + cihaz içi gerçek OCR (`google_mlkit_text_recognition`) & gelişmiş Türkçe fiş/POS/hesap tutar ayrıştırıcı entegre edildi.
  - `lib/services/sms_expense_detector.dart`, `lib/main.dart` & `MainActivity.kt`: Pano/SMS algılamanın ilk kopyalamadan sonra takılı kalması giderildi; test/simülasyon metinleri kalıcı kara listeye alınmıyor, gerçek SMS'ler aynı gün içinde deterministik parmak izi ile korunuyor.
  - `lib/widgets/sms_expense_prompt_dialog.dart`, `account_provider.dart`, `capital_provider.dart`, `dashboard_screen.dart`, `add_transaction_screen.dart`, `transactions_screen.dart`: "Evet, Hemen İşle" akışı atomik hale getirildi; hesap bakiyesi düşümü (`accountsProvider`), gider kaydı (`capitalProvider`), durum yenileme, diyalog kapatma ve SnackBar geri bildirimi tüm ekranlardan sorunsuz çalışıyor; eşzamanlı yükleme/mutasyon yarış koşulları düzeltildi.
- `[x]` **Aşama 2: Minimalist Neobank Dashboard & Kompakt 4x1 Android Ana Ekran Widget'ı**
  - `lib/features/dashboard/presentation/dashboard_screen.dart`: Şişkin/tekrarlı kartların temizlenmesi (`_SparklineChart`, tekrarlı `_IncomeExpenseRow`, `_BurnRateCard` kaldırılması); temiz Başlık, Hero Bakiye Kartı + kompakt Nakit Akışı şeridi, 4 Hızlı İşlem (`Para Ekle`, `Gider Ekle`, `Transfer`, `Sesli/AI Giriş`), birleştirilmiş `_BudgetHealthCard`, tek satır `_SmartInsightPill`, `_UpcomingBillsPreview` ve `_RecentTransactionsSection`; sıfır RenderFlex overflow.
  - Android Ana Ekran Widget'ı (`leita_wallet_widget.xml`, `leita_wallet_widget_info.xml`, `LeitaWalletWidgetProvider.kt`, `MainActivity.kt`): 4x2 yerine kompakt **4x1** tasarım (`minHeight="50dp"`, `targetCellWidth="4"`, `targetCellHeight="1"`), solda Net Toplam Bakiye, sağda doğrudan ilgili akışı açan `+ Gelir`, `- Gider`, `🎙️ Sesli/AI` deep-link kısayolları.
- `[x]` **Aşama 3: Hibrit Banka Çözümü (Sesle Harcama/Hesap, Banka Bildirim Dinleyici, Kamera ile Fiş Tarama)**
  - Sesle Harcama & Hesap Oluşturma (`speech_to_text` + `lib/services/voice_expense_service.dart`): Gemini AI + çevrimdışı Türkçe NLP/regex ayrıştırıcı ile sesli komutlardan tutar, tür, kategori, banka/hesap ve not doldurma.
  - Android Banka Bildirim Dinleyici (`NotificationListenerService` Kotlin + `MethodChannel`): Türk bankalarının push bildirimlerini yakalama, Ayarlar üzerinden izin yönlendirmesi, `SmsExpenseDetector` ile ayrıştırıp onay diyaloğu açma.
  - Fiziksel Fiş / POS Slibi Kamera Taraması: AI Tarama menüsüne Galeri yanına doğrudan Kamera (`ImageSource.camera`) seçeneği eklenmesi.
- `[x]` **Aşama 4: Biyometrik Kilit & 4 Haneli PIN Güvenliği**
  - `local_auth` + güvenli PIN saklama (`flutter_secure_storage` / hash'li depolama — düz metin PIN yok).
  - `lib/services/biometric_service.dart` & `lib/features/auth/presentation/biometric_lock_screen.dart`: Parmak izi / Yüz tanıma + 4 haneli PIN yedeği, Ayarlar'dan açma/kapama ve PIN belirleme/değiştirme, soğuk başlatma ve arka plandan dönüşte kilitleme.
- `[x]` **Aşama 5: PDF & Excel/CSV Muhasebe Dışa Aktarma ve Paylaşım**
  - `pdf`, `printing` / `excel`, `share_plus` entegrasyonu ve `lib/services/report_export_service.dart`.
  - Türkçe karakter destekli (Unicode TTF fontlu) A4 Aylık Finansal Özet PDF, `.xlsx` ve `.csv` üretimi; Ayarlar (*Veri & Raporlama*) ve Analiz (*Rapor Dışa Aktar*) ekranlarından WhatsApp/E-posta/Drive paylaşımı.
- `[x]` **Aşama 6: Release APK Derleme, AI_CONTEXT.md Güncellemesi & GitHub Push**
  - `android/app/proguard-rules.pro` ve `android/app/build.gradle.kts` release yapılandırması; yerel imzalama keystore + `android/key.properties` (kesinlikle `.gitignore` içinde, repoya gizli bilgi yok).
  - `flutter analyze` (0 hata/uyarı), `flutter test`, `flutter build apk --release` doğrulamaları.
  - `AI_CONTEXT.md` & `PROGRESS.md` son güncellemesi, temiz `git status` kontrolü ve `origin main` push.
- `[x]` **v1.1 Aşama 1: Analiz Demo Veri Temizliği & Hesap Hareketleri Bağlantısı**
  - `analytics_screen.dart`: Sabit `18.450 ₺` demo tutarı, sahte 6 aylık trend dizisi ve sabit kategori oranları temizlendi; gerçek hesaplamalar & Empty State eklendi.
  - `account_detail_screen.dart`: `"Tüm hareketler yakında!"` yer tutucusu gerçek hesap hareketleri ve Cüzdan geçmiş sekmesi yönlendirmesine bağlandı.
- `[x]` **v1.1 Aşama 2: Abonelik 1 Gün Önce Saat 10:00 Otomatik Hatırlatıcı (`zonedSchedule`)**
  - `pubspec.yaml`, `notification_service.dart`, `subscriptions_provider.dart`: `timezone` paketi + `Europe/Istanbul` zaman dilimi, `computeNextReminderDate` (ay sonu/Şubat sınırları + ödendiğinde sonraki aya erteleme), Android `inexactAllowWhileIdle` ile `zonedSchedule` planlama ve ekleme/güncelleme/ödeme/iptal yaşam döngüsü bağlama (`SharedPreferences` ile hatırlatıcı tercihi kalıcılığı).
- `[x]` **v1.1 Aşama 3: Cüzdan & Ayarlar Dengeli Minimalist Sadeleştirme & Modülerleştirme**
  - `transactions_screen.dart` -> `widgets/{wallet_overview_cards,wallet_accounts_section,wallet_upcoming_section}.dart` (`ValueKey` ve overflow korumalı satırlar/FittedBox, tüm özellikler korundu).
  - `settings_screen.dart` -> `widgets/{settings_profile_banner,settings_tiles,settings_modals}.dart`; `SettingsSecurityBanner` gerçek `securityLockProvider` (`biometricEnabled` / `pinEnabled && hasPin`) durumuna bağlandı; `360x780 @ TextScaler(1.25)` testleri geçti.
- `[x]` **v1.1 Aşama 4: Tam Cloud Firestore Sync (Abonelik + Borç + Tombstone) & `firestore.rules`**
  - `cloud_sync_service.dart`, `account_provider.dart`, `capital_provider.dart`, `subscriptions_provider.dart`, `debts_provider.dart`, `settings_screen.dart`: `users/{uid}/subscriptions` & `users/{uid}/debts` iki yönlü eşitleme, `SharedPreferences` tombstone silme takibi (`isDeleted: true`) ve senkronizasyon sonrası provider yenileme kancaları.
  - `firestore.rules` (`firestore-rules-author`): Yalnızca sahip kullanıcı (`request.auth.uid == uid`) erişimi, şema/alan doğrulaması (`merge: true` tombstone desteği dahil) ve varsayılan red (`allow read, write: if false`).
- `[x]` **v1.1 Aşama 5: Hafif Telefon APK (`--split-per-abi`), Final Doküman & Doğrulama**
  - `flutter build apk --release --split-per-abi`: `app-arm64-v8a-release.apk` (`48.5 MB`), `app-armeabi-v7a-release.apk` (`42.7 MB`), `app-x86_64-release.apk` (`50.6 MB`).
  - `AI_CONTEXT.md`, `PROGRESS.md` & `walkthrough.md` güncellendi; `flutter analyze` (`0 sorun`), `flutter test` (`74/74`), temiz `git status` doğrulanıp `origin main` dalına pushlandı.

---

## 📁 Değiştirilen / Oluşturulan Dosyalar & Commit Geçmişi

| Aşama | Durum | Değiştirilen / Oluşturulan Dosyalar | Commit Hash | Özet / Notlar |
|---|---|---|---|---|
| Aşama 0 | `[x]` | `PROGRESS.md` | `Phase 1 commit` | Canlı ilerleme takip dokümanı oluşturuldu ve kod tabanı keşfi tamamlandı. |
| Aşama 1 | `[x]` | `lib/services/ai_vision_service.dart`, `lib/services/sms_expense_detector.dart`, `lib/widgets/sms_expense_prompt_dialog.dart`, `lib/main.dart`, `android/app/src/main/kotlin/com/leita/leita_wallet/MainActivity.kt`, `lib/features/transactions/providers/account_provider.dart`, `lib/features/dashboard/providers/capital_provider.dart`, `lib/features/dashboard/presentation/dashboard_screen.dart`, `lib/features/transactions/presentation/add_transaction_screen.dart`, `lib/features/transactions/presentation/transactions_screen.dart`, `test/services/ai_vision_parser_test.dart`, `test/services/sms_expense_detector_test.dart`, `test/widgets/sms_expense_prompt_dialog_test.dart` | `Phase 1 commit` | Gerçek ML Kit OCR & Türkçe fiş/hesap parser, günlük SMS deduplikasyonu, atomik prompt diyaloğu + provider eşzamanlılık güvenliği ve 37 birim/widget testi tamamlandı. |
| Aşama 2 | `[x]` | `dashboard_screen.dart`, `widgets/budget_health_card.dart`, `widgets/upcoming_bills_preview.dart`, `widgets/ai_quick_entry_sheet.dart`, `lib/main.dart`, `LeitaWalletWidgetProvider.kt`, `MainActivity.kt`, `leita_wallet_widget.xml`, `leita_wallet_widget_info.xml`, `widget_btn_{ai,expense,income}.xml`, `test/features/dashboard/dashboard_screen_test.dart` | `2487aee` | Minimalist dashboard + 4x1 widget deep-link; 42/42 test, analyze 0. |
| Aşama 3 | `[x]` | `pubspec.yaml`, `lib/services/voice_expense_service.dart`, `lib/widgets/voice_command_sheet.dart`, `ai_quick_entry_sheet.dart`, `add_transaction_screen.dart`, `transactions_screen.dart`, `settings_screen.dart`, `lib/main.dart`, `AndroidManifest.xml`, `BankNotificationListenerService.kt`, `MainActivity.kt`, `test/services/voice_expense_service_test.dart` | `6bf837b` | Sesle gider/gelir/hesap, kamerayla fiş tarama, Android BankNotificationListenerService; 53/53 test, analyze 0. |
| Aşama 4 | `[x]` | `pubspec.yaml`, `AndroidManifest.xml`, `MainActivity.kt` (`FlutterFragmentActivity`), `lib/services/biometric_service.dart`, `lib/features/auth/providers/security_lock_provider.dart`, `lib/features/auth/presentation/biometric_lock_screen.dart`, `lib/main.dart`, `settings_screen.dart`, `test/services/biometric_service_test.dart` | `667cad7` | `local_auth` parmak izi/yüz + tuzlanmış SHA-256 4 haneli PIN kilidi & yaşam döngüsü koruması; 58/58 test, analyze 0. |
| Aşama 5 | `[x]` | `pubspec.yaml`, `assets/fonts/roboto-regular.ttf`, `assets/fonts/roboto-bold.ttf`, `lib/services/report_export_service.dart`, `lib/widgets/report_export_sheet.dart`, `settings_screen.dart`, `analytics_screen.dart`, `test/services/report_export_service_test.dart` | `b911bdf` | Türkçe Unicode TTF destekli A4 PDF, 2 sekmeli Excel (.xlsx), UTF-8 BOM CSV & paylaşım; 61/61 test, analyze 0. |
| Aşama 6 | `[x]` | `.gitignore`, `android/build.gradle.kts`, `android/app/build.gradle.kts`, `android/app/proguard-rules.pro`, `AI_CONTEXT.md`, `PROGRESS.md` | `bb5776a` | ProGuard/R8 kuralları, yerel release imzalama, Release APK (`111.01 MB`), 61/61 test, analyze 0. |
| v1.1 Aşama 1 | `[x]` | `lib/features/analytics/presentation/analytics_screen.dart`, `lib/features/transactions/presentation/account_detail_screen.dart`, `test/features/analytics/analytics_screen_test.dart` | `387381b` | Sahte `18.450 ₺` demo verileri temizlendi, Empty State + gerçek hesap geçmişi bağlandı; 63/63 test, analyze 0. |
| v1.1 Aşama 2 | `[x]` | `pubspec.yaml`, `pubspec.lock`, `lib/core/utils/notification_service.dart`, `lib/features/subscriptions/providers/subscriptions_provider.dart`, `test/services/subscription_reminder_test.dart` | `4bc356d` | Ödeme gününden 1 gün önce saat 10:00 gerçek `zonedSchedule` hatırlatıcısı, `computeNextReminderDate` ve yaşam döngüsü bağlaması; 69/69 test, analyze 0. |
| v1.1 Aşama 3 | `[x]` | `transactions_screen.dart`, `lib/features/transactions/presentation/widgets/wallet_*.dart`, `settings_screen.dart`, `lib/features/settings/presentation/widgets/settings_*.dart`, `cloud_sync_service.dart` (lazy getter), `test/features/transactions/wallet_and_settings_overflow_test.dart` | `9089917` | Cüzdan (1452 satır) ve Ayarlar (918 satır) modülerleştirildi, dinamik güvenlik banner'ı bağlandı; `360x780 @ 1.25x` sıfır taşma; 71/71 test, analyze 0. |
| v1.1 Aşama 4 | `[x]` | `lib/services/cloud_sync_service.dart`, `account_provider.dart`, `capital_provider.dart`, `subscriptions_provider.dart`, `debts_provider.dart`, `settings_screen.dart`, `firestore.rules`, `test/services/cloud_sync_tombstone_test.dart` | `6341234` | Abonelik/Borç iki yönlü sync + `isDeleted` tombstone takibi + `firestore.rules`; 74/74 test, analyze 0. |
| v1.1 Aşama 5 | `[x]` | `AI_CONTEXT.md`, `PROGRESS.md`, `walkthrough.md` (artifact) | `1cd6837` | Split-ABI Release APK (`arm64-v8a: 48.5 MB`, `armeabi-v7a: 42.7 MB`, `x86_64: 50.6 MB`), 74/74 test, analyze 0, final doküman & push. |
| v1.2 Faz 1–4 | `[x]` | ProGuard R8 + `CrashLogService`, `test/sms_parser_test.dart` (60), Share Sheet + offline kuyruk + ön işleme, `financial_intelligence_service.dart`, `FLAG_SECURE` + PBKDF2/AES `.leitabackup`, <750 satır modülerleştirme, `integration_test/app_test.dart`, Koyu Tema & `AUTONOMOUS_CHANGELOG.md` | `autonomous/nightly-v1.2 -> main` | Açılış çökmesi çözüldü (`PID` hayatta); `175/175` test + emülatör `360x640` integration_test + 400 olaylı `monkey` (0 çökme), `analyze` 0, **`app-arm64-v8a-release.apk` (`49.46 MB`)**. |
| v1.3 Cila Sprinti | `[x]` | `lib/core/theme/theme_colors.dart`, `app_colors.dart` (`onWarningContainer`), kalan 5 büyük ekran modülerleştirildi (`<720` satır), 5 ana sekme + `AiAdvisorScreen` gerçek Koyu Mod + Top-10 A11y (`Semantics`/`tooltip`), ~1,85 MB kullanılmayan PNG temizliği, `v1_2_interactive_features_test.dart`, genişletilmiş `integration_test/app_test.dart` | `autonomous/polish-v1.3 -> main` | `flutter analyze` **0 sorun**, **`181/181`** test, emülatör `360x640` Açık+Koyu integration_test + **500 olaylı `monkey` (0 çökme)**, **`app-arm64-v8a-release.apk` (`47.72 MB`)**. |
| v1.4 Evrim Sprinti | `[x]` | `AppConstants` + `AppDateUtils.isImpulseHour` (`23:00–04:00` wrap-around), `52` ikincil ekran/modal/ortak widget tam Koyu Mod, `category_budget_provider.dart` + `category_budgets_card.dart` (+ şifreli yedek), `bulk_sms_import_service.dart` + `bulk_sms_import_sheet.dart` (`AiQuickEntrySheet`), `date_utils_impulse_test.dart`, `category_budgets_test.dart`, `bulk_sms_import_service_test.dart`, `v1_4_dark_mode_and_features_test.dart`, genişletilmiş `integration_test/app_test.dart` | `autonomous/evolution-v1.4 -> main` | `flutter analyze` **0 sorun**, **`202/202`** test, emülatör `360x640` Açık+Koyu integration_test + **500 olaylı `monkey` (`PID=11327`, 0 çökme)**, **`app-arm64-v8a-release.apk` (`47.91 MB`)**. |
| v1.5 Sadeleştirme & Derin QA | `[x]` | `dashboard_header.dart`, `add_transaction_screen.dart`, `add_subscription_screen.dart`, gerçek verili `notifications_screen.dart`, ortalanmış `SubscriptionEmptyState`, FAB gizleme + sadeleştirilmiş `WalletHistoryTab`, `BurnRateCard` `VERİ YOK`, `settings_screen.dart` 2FA SharedPreferences + katlanabilir Geliştirici Araçları, gerçek `Bu Cihaz (Android)` oturumu, `deep_qa_click_all_test.dart` | `autonomous/ux-simplify-v1.5 -> main` | `flutter analyze` **0 sorun**, **`205/205`** test, `360x640` `deep_qa_click_all` + `app_test` + **500 olaylı `monkey` (`PID=13921`, 0 çökme)**, canlı Açık+Koyu AFTER ekran görüntüsü doğrulandı, **`app-arm64-v8a-release.apk` (`47.91 MB`)**. |
| v2.0 Kapsamlı Yenileme | `[x]` | `app_toast.dart`, `auth_service.dart`, `auth_provider.dart`, `app_database.dart`, `database_provider.dart`, `leita_design_system.dart`, `app_profile_avatar_button.dart`, `quick_actions_row.dart`, `budget_health_card.dart`, `ic_stat_leita.xml`, `voice_expense_service.dart`, `voice_command_sheet.dart`, `account_detail_*.dart`, `settings_*.dart`, `profile_security_*.dart`, `encrypted_backup_service.dart`, `subscription_brand_catalog.dart`, 4x2 `leita_wallet_widget.xml` & `LeitaWalletWidgetProvider.kt`, 4 yeni birim test dosyası | `autonomous/v2.0-overhaul -> main` | `flutter analyze` **0 sorun**, **`216/216`** test, `360x640` `app_test` + `deep_qa_click_all` + **500 olaylı `monkey` (0 FATAL/ANR)**, canlı Açık+Koyu ekran görüntüleri doğrulandı, **`app-arm64-v8a-release.apk` (`47.8 MB`)**. |

---

## ✅ Doğrulama Sonuçları (`flutter analyze`, Testler, Release APK)

| Kontrol | Kapsam / Komut | Sonuç | Tarih (UTC) | Detay |
|---|---|---|---|---|
| `flutter analyze` | `C:\src\flutter\bin\flutter.bat analyze` | ✅ Başarılı (0 sorun) | `2026-12-02T13:15Z` | `No issues found!` |
| Birim & Widget Testleri | `C:\src\flutter\bin\flutter.bat test` | ✅ Başarılı (216/216 geçti) | `2026-12-02T13:15Z` | Tüm v1.0–v2.0 testleri (216/216) geçti |
| Emülatör Derin Integration QA | `deep_qa_click_all_test.dart` & `app_test.dart` (`360x640`) | ✅ Başarılı (2/2 geçti) | `2026-12-02T13:15Z` | Tüm sekmeler, formlar, toplu SMS, kategori bütçeleri, Açık+Koyu modlar hatasız gezildi |
| Emülatör Monkey Stres Testi | `adb shell monkey -p com.leita.leita_wallet ... -v 500` | ✅ Başarılı (0 çökme) | `2026-12-02T13:15Z` | 500 olay (`Events injected: 500`), 0 FATAL/ANR |
| Universal Release APK | `C:\src\flutter\bin\flutter.bat build apk --release` | ✅ Başarılı (`118.8 MB`) | `2026-12-02T13:15Z` | `build\app\outputs\flutter-apk\app-release.apk` (`118,815,787` bayt) |
| Split-ABI Release APK | `C:\src\flutter\bin\flutter.bat build apk --release --split-per-abi` | ✅ Başarılı (`47.8 MB` ARM64) | `2026-12-02T13:15Z` | `app-arm64-v8a-release.apk` (`47.8 MB`), `app-armeabi-v7a-release.apk` (`42.0 MB`), `app-x86_64-release.apk` (`49.9 MB`) |

---

## 🧭 Kaldığımız Yer / Sonraki Adım

> **Token tükenmesi veya oturum kesintisi durumunda yeni oturumun sıfır kayıpla devam etmesi için:**

- **v1.0 (0–6), v1.1 (1–5), v1.2, v1.3, v1.4 VE v1.5 SADELEŞTİRME SPRİNTİ EKSİKSİZ TAMAMLANDI:**
  - Telefon kurulumu için hazır Split-ABI ARM64 APK: `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` (`47.91 MB`).
  - Firebase Firestore güvenlik kuralları: `firestore.rules` (not: makinede `firebase` CLI kurulu olmadığı için `firebase deploy --only firestore:rules` komutu Firebase projesinde ayrıca çalıştırılmalıdır).
- **TÜM AŞAMALAR TAMAMLANDI (0–6):**
  - **Aşama 1 (`1ab247b`)**: ML Kit OCR & Türkçe tutar ayrıştırıcı, günlük SMS deduplikasyonu, atomik prompt diyaloğu.
  - **Aşama 2 (`2487aee`)**: Minimalist Neobank Dashboard (7 modül) ve kompakt 4x1 Android Widget + deep-link aksiyonları.
  - **Aşama 3 (`6bf837b`)**: Sesli harcama/hesap girişi (`speech_to_text` + Gemini/yerel NLP), kamera fiş tarama ve `BankNotificationListenerService`.
  - **Aşama 4 (`667cad7`)**: Biyometrik kilit (`local_auth`) + tuzlanmış SHA-256 4 haneli PIN ve arka plan yaşam döngüsü kilidi.
  - **Aşama 5 (`b911bdf`)**: Türkçe Unicode TTF fontlu A4 PDF, 2 sekmeli Excel (`.xlsx`), UTF-8 BOM `.csv` dışa aktarım ve paylaşım.
  - **Aşama 6**: ProGuard/R8 kuralları, yerel imzalama koruması (`.gitignore`), imzalı `app-release.apk` (`111.01 MB`), `AI_CONTEXT.md` ve final doğrulamalar tamamlandı.
- **Önceki Durum (Faz 5 bitti, Faz 6 sırada):** Faz 1 (`1ab247b`), Faz 2 (`2487aee`), Faz 3 (`6bf837b`), Faz 4 (`667cad7`) ve Faz 5 tamamlandı ve pushlandı. Sıradaki: Faz 6 (`.gitignore` imzalama koruması, `proguard-rules.pro`, yerel keystore, `build.gradle.kts` R8/minify + imzalı Release APK, `AI_CONTEXT.md` & `PROGRESS.md` final güncelleme).
- **Önceki Durum (Faz 4 bitti, Faz 5 sırada):** Faz 1 (`1ab247b`), Faz 2 (`2487aee`), Faz 3 (`6bf837b`) ve Faz 4 tamamlandı ve pushlandı. Sıradaki: Faz 5 (`pdf`, `excel`, `share_plus`, Türkçe TTF fontlu `report_export_service.dart`, `report_export_sheet.dart`, `SettingsScreen` & `AnalyticsScreen` paylaşım entegrasyonu), sonra 6 (Release APK & ProGuard).
- **Önceki Durum (Faz 3 bitti, Faz 4 sırada):** Faz 1 (`1ab247b`), Faz 2 (`2487aee`) ve Faz 3 tamamlandı ve pushlandı. Sıradaki: Faz 4 (`local_auth` + tuzlanmış SHA-256 PIN `biometric_service.dart`, `security_lock_provider.dart`, `biometric_lock_screen.dart`, `FlutterFragmentActivity`, yaşam döngüsü kilidi), sonra 5 (PDF/Excel), 6 (Release APK).
- **Önceki Durum (Faz 2 bitti, Faz 3 sırada):** Faz 2 tamamlandı ve pushlandı. Sıradaki: Faz 3 (voice_expense_service, BankNotificationListenerService, kamera fiş), sonra 4 (biyometri), 5 (PDF/Excel), 6 (release APK). Aşağıdaki Aşama 2 maddeleri tarihçedir.
- **Önceki Durum (Aşama 1 Tamamlandı & Doğrulandı · Aşama 2 Başlıyor):**
  - **Aşama 0 & Aşama 1** eksiksiz tamamlandı, `flutter analyze` (0 issue) ve `flutter test` (37/37) ile doğrulandı ve `origin main` dalına commit + push yapıldı.
- **Hemen Yapılacak Sonraki Adım — Aşama 2 (Minimalist Neobank Dashboard & 4x1 Widget):**
  1. `lib/features/dashboard/presentation/dashboard_screen.dart` dosyasını `ui-ux-pro-max` + `design-taste-frontend` ilkeleriyle yeniden tasarla: `_SparklineChart` / `_BurnRateCard` / tekrarlı `_IncomeExpenseRow` kartlarını kaldır; temiz Başlık, Hero Bakiye Kartı + kompakt Nakit Akışı şeridi, 4 Hızlı İşlem (`Para Ekle`, `Gider Ekle`, `Transfer`, `Sesli/AI Giriş`), birleştirilmiş `_BudgetHealthCard`, tek satır `_SmartInsightPill`, `_UpcomingBillsPreview` ve `_RecentTransactionsSection` (0 RenderFlex overflow) uygula.
  2. Android Ana Ekran Widget'ını (`leita_wallet_widget.xml`, `leita_wallet_widget_info.xml`, `LeitaWalletWidgetProvider.kt`, `MainActivity.kt`) 4x2 yerine kompakt **4x1** formata (`minHeight="50dp"`, `targetCellWidth="4"`, `targetCellHeight="1"`) geçir; solda Net Toplam Bakiye, sağda `+ Gelir`, `- Gider`, `🎙️ Sesli/AI` deep-link butonları ekle.
  3. `flutter analyze`, `flutter test` doğrulamaları sonrası `PROGRESS.md` güncelleyip commit/push yap ve Aşama 3'e geç.

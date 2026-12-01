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

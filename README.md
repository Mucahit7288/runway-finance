# 💳 Leita Wallet - Personal Finance & Capital Management

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Riverpod](https://img.shields.io/badge/Riverpod-State_Management-blue?style=for-the-badge)
![SQLite](https://img.shields.io/badge/SQLite-Drift_DB-003B57?style=for-the-badge&logo=sqlite&logoColor=white)
![Local-First](https://img.shields.io/badge/Architecture-Local--First_Offline-success?style=for-the-badge)

**Leita Wallet**, kişisel kullanım odaklı, **Local-First (yerel veritabanı öncelikli)**, çevrimdışı çalışabilen ve sunucusuz (*serverless*) mobil "Finans, Harcama Takibi ve Sermaye Yönetimi" uygulamasıdır.

Klasik aylık maaş bütçelemesi yerine, **düzensiz toplu sermaye girişleri**, **günlük güvenli harcama limiti (*Burn-Rate*)**, **devreden bakiye (*Carry-Over*)** ve **yapay zeka destekli finansal sağlık analizi** mantığıyla çalışır.

---

## ✨ Öne Çıkan Özellikler

### 📊 1. Sermaye & Burn-Rate Yönetimi (Dashboard)
- **Düzensiz Sermaye Desteği:** Proje ödemesi veya toplu para girişlerini hedef bitiş tarihi belirleyerek kaydetme.
- **Günlük Güvenli Harcama Limiti:** Kalan sermaye ve sabit giderlere göre her gün harcanabilecek güvenli bütçeyi dinamik hesaplama.
- **Devreden Bakiye (Carry-Over):** Dünden kalan harcanmamış bütçeyi bugünün bütçesine ekleme.
- **Tek Tık Hızlı Harcama:** 🚬 Sigara (110₺), ☕ Kahve (60₺), 🍔 Yemek (150₺), 🚌 Otobüs (20₺) butonlarıyla anında kayıt.

### 🧾 2. Harcama Geçmişi & Fiş Okuma (Transactions)
- Kronolojik harcama/gelir listesi.
- **Dürtüsel Harcama Tespiti:** Gece 00:00 – 05:00 saatleri arasındaki harcamalara otomatik `⚠️ Dürtüsel` rozeti atama.
- **Manuel & Fiş Okuma (OCR):** Kategori bazlı manuel harcama ekleme ve animasyonlu fiş okuma simülasyonu.

### 📈 3. Analiz & Grafikler (Analytics)
- **Donut PieChart:** Kategorilere göre harcama dağılımı (% ve TL) ve lejant listesi.
- **Burn-down LineChart:** İdeal tüketim hızı ile gerçek harcama çizgisinin kıyaslaması.
- **Geçen Ay Kıyaslaması:** Kategorilerdeki aylık artış/azalış göstergeleri (🔴 / 🟢).

### 📅 4. Abonelikler & Sabit Giderler (Subscriptions)
- Kira, yurt, fatura, Spotify/Netflix vb. sabit giderlerin ödeme günü takibi.
- Ödeme gününe yaklaşan kartlar için uyarı rozetleri (`2 gün kaldı ⚠️`).
- **"Ödendi İşaretle"** tıklandığında tutarı otomatik sermaye havuzundan düşme.

### 🤝 5. Borç & Alacak Yönetimi (Debts)
- Alacaklar (zümrüt yeşili), Borçlar (kırmızı) ve Net Durum (`Alacak - Borç`) hesaplaması.
- "Tümü", "Alacaklar", "Borçlar" filtre sekmeleri.
- Ödendi/Kapandı durumu (`line-through`) ve WhatsApp ödeme hatırlatma simülasyonu.

### 🧠 6. Leita AI - Akıllı Finans Danışmanı (AI Advisor)
- 100 üzerinden dinamik **Sermaye Sağlık Skoru** (*Mükemmel 🌟, İyi 👍, Dikkat ⚠️, Kritik 🚨*).
- Otomatik üretilen 4 akıllı içgörü (Burn-rate, Gece anomalisi, Alışkanlık harcamaları uyarısı, Sabit gider rezerve).
- Hazır soru çipleri ve özel tavsiye soru-cevap simülatörü (Google Gemini API entegrasyonuna hazır).

---

## 🛠️ Teknolojiler & Bağımlılıklar

- **Framework:** Flutter (Android Native APK target)
- **State Management:** `flutter_riverpod` (StateNotifier & Provider)
- **Local Database:** `drift`, `sqlite3_flutter_libs`, `path_provider`, `path`
- **Code Generation:** `drift_dev`, `build_runner`
- **UI & Charts:** `fl_chart`, Custom Glassmorphic Dark UI design system
- **System & AI Ready:** `home_widget`, `google_generative_ai`, `google_mlkit_text_recognition`

---

## 📂 Proje Mimarısı (Clean Architecture / Feature-First)

```text
lib/
├── core/
│   ├── constants/        # AppColors, AppConstants
│   ├── providers/        # DatabaseProvider (Global Singleton)
│   ├── theme/            # AppTheme (Dark Mode Glassmorphic)
│   └── utils/            # CalculationUtils, DateUtils
├── data/
│   ├── database/         # AppDatabase (Drift 6 Tables Schema)
│   └── repositories/     # Capital, Transaction, Subscription, Debt Repositories
├── features/
│   ├── ai_advisor/       # AI Advisor Screen & State Notifier
│   ├── analytics/        # Analytics Screen & fl_chart integration
│   ├── dashboard/        # Dashboard Screen & CapitalNotifier
│   ├── debts/            # Debts Screen & DebtsNotifier
│   ├── subscriptions/    # Subscriptions Screen & SubscriptionsNotifier
│   └── transactions/     # Transactions Screen & Expense Form
├── widgets/              # GlassCard, Custom Buttons, Common UI
└── main.dart             # App Entry Point & Navigation
```

---

## 🚀 Kurulum & Çalıştırma

### 1. Depoyu Klonlayın
```bash
git clone https://github.com/KULLANICI_ADI/LeitaWalletApp.git
cd LeitaWalletApp
```

### 2. Bağımlılıkları Yükleyin
```bash
flutter pub get
```

### 3. Drift Kod Üretimini Çalıştırın (Gerekirse)
```bash
dart run build_runner build --delete-conflicting-outputs
```

### 4. Uygulamayı Başlatın (Cihazda / Emülatörde)
```bash
flutter run
```

### 5. Production APK Derleme
```bash
flutter build apk --release
```
Derlenen APK dosyası `build/app/outputs/flutter-apk/app-release.apk` konumunda oluşturulur.

---

## 📄 Lisans
Bu proje kişisel kullanım amacıyla geliştirilmiştir.

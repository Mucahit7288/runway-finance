# LeitaWalleT v3.0 — Mobil Arayüz Spesifikasyonu (`PROJECT_SPEC.md`)

> **Platform:** Android / Flutter (Material 3, Riverpod, Drift SQLite)  
> **Metodoloji:** `arayuz-skilli` (Reference-First UI/UX Workflow)  
> **Kapsam:** Sıfır özellik kaybıyla tüm mobil arayüzün referans destekli yeniden tasarımı

---

## 1. Marka, Hedef Kitle & Ürün Kapsamı
- **Ürün:** LeitaWalleT — Türkçe kişisel finans, çoklu banka/kart/yatırım cüzdanı, abonelik takibi, kategori bütçeleri, sesli komut ve AI/OCR fiş tarama uygulaması.
- **Tasarım İlkesi:** Abartısız, yüksek kontrastlı, tek el / başparmak dostu (≥48dp dokunma alanı), `tabularFigures` destekli net tipografi; sıfır sahte veri ve sıfır yapay süsleme.

---

## 2. Faz 1 — Canlı Referans İncelemesi (Benchmarklar)
*(Dribbble HTTP 202 bot koruması nedeniyle bypass edilmeden atlandı; aşağıdaki 2 canlı vitrin incelendi.)*

1. **Awwwards — VELTO Fintech App**  
   - URL: `https://www.awwwards.com/sites/velto-fintech-app-concept`  
   - Detay: `https://www.awwwards.com/inspiration/transfers-card-controls-and-savings-velto-fintech-app-concept`  
   - Uyarlanan kalıplar: Sıcak kırık beyaz zemin (`#F4F6F3`), derin orman yeşili (`#0F231B`) yüksek yarıçaplı hero kart, büyük tam sayı + küçük kuruş (`,00 ₺`) hiyerarşisi, hero içi yüksek kontrastlı aksiyon hapları ve kapsül aktif sekme göstergesi.

2. **60fps.design — Gerçek Yayındaki Mobil Finans Uygulamaları**  
   - **Revolut:** `https://60fps.design/apps/revolut` — Kenarlardan ayrık, güvenli alan uyumlu yüzen kapsül alt navigasyon barı (`LeitaFloatingNavBar`) ve kenarlardan ayrık yüksek yarıçaplı onay sheet'i (`showLeitaInsetConfirmSheet`).
   - **Wise:** `https://60fps.design/apps/wise` — Koyu obsidyen zemin (`#0C100E`) üzerinde katmanlı koyu kartlar (`#151B18` / `#1D2521`) ve göz yormayan canlı zümrüt aksan (`#34D399`).
   - **Five Cents:** `https://60fps.design/shots/five-cents-expense-swipe-interaction-pie-animation` — Analiz ekranında yuvarlatılmış uçlu kalın segmentli halka grafik (`StrokeCap.round`) ve `[renk noktası] [kategori] [oran rozeti] ... [tabular tutar]` satır ritmi.

---

## 3. Renk Sistemi (Açık & Koyu)

| Token | Açık Tema | Koyu Tema | Kullanım |
|---|---|---|---|
| Canvas / Background | `#F4F6F3` | `#0C100E` | Ana sayfa zemini |
| Surface / Card | `#FFFFFF` | `#151B18` | Standart kart yüzeyleri |
| Surface Low / Chip | `#EAEFEA` | `#1D2521` | Rozet, hap ve alt yüzey |
| Border / Hairline | `#E2E7E1` | `#26312C` | 1px ince kart kenarlığı |
| Text Primary | `#101814` | `#F2F6F3` | Başlık ve tutarlar |
| Text Muted | `#5D6A62` | `#94A69B` | Alt başlık ve etiketler |
| Accent Green | `#059669` | `#34D399` | Gelir, olumlu durum, seçili vurgu |
| Hero Gradient | `#0F231B → #163327` | `#10261D → #0C1D16` | Toplam Varlık / Özet hero kartları |
| Hero Accent Pill | `#D4F658` (koyu metin `#0F231B`) | `#34D399` (koyu metin `#081711`) | Hero birincil aksiyon ve aktif sekme kapsülü |
| Nav Bar | `#0F231B` yüzen kapsül | `#151B18` yüzen kapsül | 5 sekmeli alt navigasyon |

---

## 4. Tipografi & Ölçü Tokenları
- **Font:** `Inter` + tüm parasal/yüzdelik rakamlarda `FontFeature.tabularFigures()`.
- **Yatay Sayfa Boşluğu:** `16dp` (`LeitaDesignTokens.horizontalPadding`).
- **Kart Yarıçapları:** Standart kart `20dp`, Hero kart `24dp`, Alt bar kapsülü `28dp`, Bottom sheet `26dp`.
- **Dokunma Hedefleri:** Etkileşimli kontrollerde minimum `48dp`.
- **Hareket Kuralları:** `200–280ms` `Curves.easeOutCubic`, dokunsal geri bildirim (`HapticFeedback.selectionClick` / `lightImpact`), sade `FadeTransition` + hafif dikey `SlideTransition`.

---

## 5. Ekran Mimarisi (5 Sekme — Sıfır Özellik Kaybı)
1. **Cüzdan (`wallet`):** Koyu orman hero net varlık kartı (hızlı `+ Hesap Ekle` ve `Transfer` butonlarıyla), yatay kaydırılabilir banka renkli kart şeridi, mevcut CRUD/sesli hesap ekleme/borçlar/yaklaşan ödemeler/geçmiş sekmesi ve tüm filtreler.
2. **Abonelikler (`subscriptions`):** Koyu orman aylık sabit yük hero kartı, renkli marka ikonlu (`YouTube`, `Spotify`, `Claude`, `Vodafone` vb.) gruplanmış abonelik listesi ve özel ikon/renk seçici.
3. **Ana Sayfa (`dashboard`):** Minimalist başlık + senkronize profil avatarı, koyu orman hero toplam varlık kartı (kuruş hiyerarşili bakiye + renkli hesap dağılım çubuğu + gelir/gider şeridi), 4'lü hızlı aksiyon satırı (`Para Ekle`, `Gider Ekle`, `Transfer`, `Sesli / AI`), bütçe sağlık kartı, akıllı içgörü hapı, yaklaşan ödemeler ve son hareketler.
4. **Analiz (`analytics`):** Five Cents çizgisinde yuvarlatılmış segmentli halka grafik + gruplanmış kategori satırları, dönem seçici, yanma hızı, aylık trend, kategori bütçeleri, What-If simülatörü, finansal zeka kartları ve PDF/Excel/CSV rapor dışa aktarımı.
5. **Ayarlar (`settings`):** `20dp` yuvarlatılmış temiz gruplanmış ayar kartları, profil & güvenlik, biyometri/PIN, bildirimler, tema, şifreli `.leitabackup`, bulut senkronizasyonu ve geliştirici araçları.

---

## 6. Fintech Audio-Tactile Ses Sistemi (C-Majör Armonik Aile)
Apple Pay (2 notalı yükselen kristal zil), Revolut (yumuşak dokunsal mikro-tık/marimba) ve Chime (sıcak, kaygı azaltan geri bildirim) prensiplerine göre sentezlenmiş 10 adet düşük gecikmeli Android `SoundPool` sesi (`android/app/src/main/res/raw/sfx_*.wav`, toplam ~203 KB):
- `sfx_tap.wav` (22ms): Numpad, kategori hapları, mikro-tıklamalar
- `sfx_tab.wav` (32ms): Yüzen kapsül alt sekme geçişi
- `sfx_income.wav` (420ms): `C6 → G6` yükselen kristal gelir/yükleme zili
- `sfx_expense.wav` (220ms): `E5 → C5` sıcak marimba gider onayı
- `sfx_transfer.wav` (380ms): `C5 → E5 → G5` 3 notalı yükselen transfer arpeji
- `sfx_success.wav` (320ms): `G5 → C6` başarı onayı (toast / ayar)
- `sfx_unlock.wav` (240ms): Tok kilit sesi + `E6` kristal parıltı (giriş / biyometrik kilit)
- `sfx_voice_start.wav` (160ms): `A5 → D6` sesli komut dinleme başlangıcı
- `sfx_warning.wav` (220ms): `D4 → A3` yumuşak düşük frekanslı uyarı/hata
- `sfx_delete.wav` (130ms): Yumuşak silme düşüş tonu

**Kurallar:** Telefon sessiz/titreşimdeyse (`RINGER_MODE_NORMAL` dışı) ses çalmaz; Ayarlar → **Ses Efektleri** anahtarıyla (`ui_sounds_enabled`) tek dokunuşla açılıp kapatılabilir.

---

## 7. Klasör Yapısı (Özet)
- `lib/core/constants/app_colors.dart` — Çekirdek renk sabitleri
- `lib/core/theme/{app_theme,theme_colors}.dart` — Açık/Koyu tema & `BuildContext` kısayolları
- `lib/core/utils/sound_service.dart` — `UiSound` ve `AppSoundService`
- `lib/core/widgets/leita_design_system.dart` — `LeitaDesignTokens`, `LeitaPageAppBar`, `LeitaHeroCard`, `LeitaFloatingNavBar`, `LeitaFormattedAmountText`, `showLeitaInsetConfirmSheet`
- `android/app/src/main/res/raw/sfx_*.wav` — 10 adet C-Majör PCM WAV ses efekti
- `android/app/src/main/kotlin/com/leita/leita_wallet/MainActivity.kt` — `SoundPool` yerel ses motoru
- `lib/main.dart` — 5 sekmeli kabuk ve `LeitaFloatingNavBar` entegrasyonu
- `lib/features/{dashboard,transactions,subscriptions,analytics,settings}/` — Modüler ekranlar ve bileşenler

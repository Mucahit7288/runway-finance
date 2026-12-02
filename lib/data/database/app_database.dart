import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'app_database.g.dart';

// ============================================================
// TABLE 1: CapitalInflows - Ana Sermaye Girişleri
// Klasik aylık maaş yerine düzensiz toplu para girişlerini takip eder.
// ============================================================
class CapitalInflows extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Gelen toplam para miktarı (Örn: 30.000 TL)
  RealColumn get totalAmount => real()();

  /// Harcadıkça düşen kalan sermaye
  RealColumn get remainingAmount => real()();

  /// Paranın alındığı tarih
  DateTimeColumn get receivedDate => dateTime()();

  /// Bu paranın dayanması hedeflenen bitiş tarihi
  DateTimeColumn get targetEndDate => dateTime().nullable()();

  /// Aktif sermaye girişi mi?
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

// ============================================================
// TABLE 2: Categories - Harcama Kategorileri
// ============================================================
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Kategori adı (Yemek, Ulaşım, Sigara, Alışveriş vb.)
  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// Material icon adı
  TextColumn get icon => text().withLength(min: 1, max: 50)();

  /// Renk hex kodu (Örn: #FF5722)
  TextColumn get colorHex => text().withLength(min: 4, max: 9)();

  /// Varsayılan (silinemeyen) kategori mi?
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
}

// ============================================================
// TABLE 3: Transactions - Harcama / Gelir Kayıtları
// ============================================================
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Harcama veya gelir miktarı
  RealColumn get amount => real()();

  /// Hangi kategoriye ait?
  IntColumn get categoryId => integer().references(Categories, #id)();

  /// Opsiyonel açıklama notu
  TextColumn get note => text().nullable()();

  /// İşlem tarihi
  DateTimeColumn get date => dateTime()();

  /// Gelir mi? (true: gelir, false: gider)
  BoolColumn get isIncome => boolean().withDefault(const Constant(false))();

  /// Dürtüsel / gece harcaması mı?
  BoolColumn get isImpulse => boolean().withDefault(const Constant(false))();
}

// ============================================================
// TABLE 4: QuickActions - Ana Ekran Hızlı Harcama Butonları
// ============================================================
class QuickActions extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Buton başlığı (Örn: "Sigara", "Kahve")
  TextColumn get title => text().withLength(min: 1, max: 50)();

  /// Varsayılan harcama miktarı (Örn: 110.0)
  RealColumn get amount => real()();

  /// Hangi kategoriye ait?
  IntColumn get categoryId => integer().references(Categories, #id)();

  /// Sıralama önceliği
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

// ============================================================
// TABLE 5: Subscriptions - Sabit Giderler & Abonelikler
// ============================================================
class Subscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Abonelik/sabit gider adı (Yurt, Kira, Spotify vb.)
  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// Aylık ödeme miktarı
  RealColumn get amount => real()();

  /// Ayın kaçında ödeniyor? (1-31)
  IntColumn get paymentDay => integer()();

  /// Hangi kategoriye ait?
  IntColumn get categoryId => integer().references(Categories, #id)();

  /// Aktif abonelik mi?
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

// ============================================================
// TABLE 6: Debts - Borç / Alacak Kayıtları
// ============================================================
class Debts extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Borçlu/alacaklı kişi adı
  TextColumn get personName => text().withLength(min: 1, max: 100)();

  /// Borç/alacak miktarı
  RealColumn get amount => real()();

  /// true: Borcum var, false: Alacağım var
  BoolColumn get isDebt => boolean()();

  /// Ödeme/tahsilat hedef tarihi
  DateTimeColumn get dueDate => dateTime().nullable()();

  /// Kapandı mı?
  BoolColumn get isSettled => boolean().withDefault(const Constant(false))();
}

// ============================================================
// DATABASE - Tüm tabloları birleştiren ana veritabanı sınıfı
// ============================================================
@DriftDatabase(tables: [
  CapitalInflows,
  Categories,
  Transactions,
  QuickActions,
  Subscriptions,
  Debts,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase({String dbFileName = 'leita_wallet.sqlite'})
      : super(_openConnection(dbFileName));

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        // Varsayılan kategorileri ekle
        await _seedDefaultCategories();
        // Varsayılan hızlı aksiyonları ekle
        await _seedDefaultQuickActions();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // Gelecek şema güncellemeleri için
      },
    );
  }

  /// Varsayılan kategorileri veritabanına ekler
  Future<void> _seedDefaultCategories() async {
    final defaults = [
      CategoriesCompanion.insert(
        name: 'Yemek',
        icon: 'restaurant',
        colorHex: '#FF5722',
        isDefault: Value(true),
      ),
      CategoriesCompanion.insert(
        name: 'Ulaşım',
        icon: 'directions_bus',
        colorHex: '#2196F3',
        isDefault: Value(true),
      ),
      CategoriesCompanion.insert(
        name: 'Sigara',
        icon: 'smoking_rooms',
        colorHex: '#795548',
        isDefault: Value(true),
      ),
      CategoriesCompanion.insert(
        name: 'Alışveriş',
        icon: 'shopping_cart',
        colorHex: '#E91E63',
        isDefault: Value(true),
      ),
      CategoriesCompanion.insert(
        name: 'Eğlence',
        icon: 'sports_esports',
        colorHex: '#9C27B0',
        isDefault: Value(true),
      ),
      CategoriesCompanion.insert(
        name: 'Sağlık',
        icon: 'local_hospital',
        colorHex: '#4CAF50',
        isDefault: Value(true),
      ),
      CategoriesCompanion.insert(
        name: 'Fatura',
        icon: 'receipt_long',
        colorHex: '#FF9800',
        isDefault: Value(true),
      ),
      CategoriesCompanion.insert(
        name: 'Diğer',
        icon: 'more_horiz',
        colorHex: '#607D8B',
        isDefault: Value(true),
      ),
    ];

    for (final category in defaults) {
      await into(categories).insert(category);
    }
  }

  /// Varsayılan hızlı aksiyonları ekler
  Future<void> _seedDefaultQuickActions() async {
    // Önce kategorileri al (seed sonrası)
    final allCategories = await select(categories).get();

    Category? findCategory(String name) {
      try {
        return allCategories.firstWhere((c) => c.name == name);
      } catch (_) {
        return null;
      }
    }

    final sigara = findCategory('Sigara');
    final yemek = findCategory('Yemek');
    final ulasim = findCategory('Ulaşım');

    final quickDefaults = <QuickActionsCompanion>[
      if (sigara != null)
        QuickActionsCompanion.insert(
          title: 'Sigara',
          amount: 110.0,
          categoryId: sigara.id,
          sortOrder: Value(0),
        ),
      if (yemek != null)
        QuickActionsCompanion.insert(
          title: 'Öğle Yemeği',
          amount: 150.0,
          categoryId: yemek.id,
          sortOrder: Value(1),
        ),
      if (ulasim != null)
        QuickActionsCompanion.insert(
          title: 'Otobüs',
          amount: 20.0,
          categoryId: ulasim.id,
          sortOrder: Value(2),
        ),
      if (yemek != null)
        QuickActionsCompanion.insert(
          title: 'Kahve',
          amount: 60.0,
          categoryId: yemek.id,
          sortOrder: Value(3),
        ),
    ];

    for (final action in quickDefaults) {
      await into(quickActions).insert(action);
    }
  }
}

/// Veritabanı bağlantısını açar (Native SQLite)
LazyDatabase _openConnection(String dbFileName) {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final safeName = dbFileName.trim().isEmpty
        ? 'leita_wallet.sqlite'
        : dbFileName.trim();
    final file = File(p.join(dbFolder.path, safeName));
    return NativeDatabase.createInBackground(file);
  });
}

import '../database/app_database.dart';

/// Kategori veritabanı işlemleri
class CategoryRepository {
  final AppDatabase _db;

  CategoryRepository(this._db);

  /// Tüm kategorileri getirir
  Future<List<Category>> getAllCategories() {
    return _db.select(_db.categories).get();
  }

  /// Tüm kategorileri Stream olarak izler
  Stream<List<Category>> watchAllCategories() {
    return _db.select(_db.categories).watch();
  }
}

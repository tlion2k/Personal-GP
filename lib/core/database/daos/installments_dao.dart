import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/installments_table.dart';

part 'installments_dao.g.dart';

@DriftAccessor(tables: [InstallmentsTable])
class InstallmentsDao extends DatabaseAccessor<AppDatabase> with _$InstallmentsDaoMixin {
  InstallmentsDao(super.db);

  Future<List<InstallmentData>> getInstallmentsByPurchase(int purchaseId) =>
      (select(installmentsTable)
            ..where((t) => t.purchaseId.equals(purchaseId)))
          .get();

  Stream<List<InstallmentData>> watchInstallmentsByPurchase(int purchaseId) =>
      (select(installmentsTable)
            ..where((t) => t.purchaseId.equals(purchaseId)))
          .watch();

  Future<List<InstallmentData>> getInstallmentsByMonth(String yearMonth) =>
      (select(installmentsTable)
            ..where((t) => t.yearMonth.equals(yearMonth)))
          .get();

  Future<void> insertInstallments(List<InstallmentsTableCompanion> entries) =>
      batch((b) => b.insertAll(installmentsTable, entries));

  Future<int> deleteInstallmentsByPurchase(int purchaseId) =>
      (delete(installmentsTable)
            ..where((t) => t.purchaseId.equals(purchaseId)))
          .go();

  Future<int> togglePaid(int id, {required bool paid}) =>
      (update(installmentsTable)..where((t) => t.id.equals(id)))
          .write(InstallmentsTableCompanion(paid: Value(paid)));
}

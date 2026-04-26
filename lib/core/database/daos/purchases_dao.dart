import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/purchases_table.dart';

part 'purchases_dao.g.dart';

@DriftAccessor(tables: [PurchasesTable])
class PurchasesDao extends DatabaseAccessor<AppDatabase> with _$PurchasesDaoMixin {
  PurchasesDao(super.db);

  Stream<List<PurchaseData>> watchPurchasesByCard(int cardId) =>
      (select(purchasesTable)
            ..where((t) => t.cardId.equals(cardId))
            ..orderBy([(t) => OrderingTerm(
                  expression: t.createdAt,
                  mode: OrderingMode.desc,
                )]))
          .watch();

  Future<List<PurchaseData>> getPurchasesByCard(int cardId) =>
      (select(purchasesTable)..where((t) => t.cardId.equals(cardId))).get();

  Future<List<PurchaseData>> getAllPurchases() => select(purchasesTable).get();

  Future<int> insertPurchase(PurchasesTableCompanion entry) =>
      into(purchasesTable).insert(entry);

  Future<int> deletePurchase(int id) =>
      (delete(purchasesTable)..where((t) => t.id.equals(id))).go();
}

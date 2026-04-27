import '../../../core/database/app_database.dart';
import '../../../shared/extensions/year_month.dart';

class PurchasesRepository {
  PurchasesRepository(this._db);
  final AppDatabase _db;

  Stream<List<PurchaseData>> watchPurchasesByCard(int cardId) =>
      _db.purchasesDao.watchPurchasesByCard(cardId);

  Future<void> addPurchase({
    required int cardId,
    required String description,
    required double totalAmount,
    required int installmentCount,
    required String startYearMonth,
  }) async {
    await _db.transaction(() async {
      final purchaseId = await _db.purchasesDao.insertPurchase(
        PurchasesTableCompanion.insert(
          cardId: cardId,
          description: description,
          totalAmount: totalAmount,
          installmentCount: installmentCount,
          startYearMonth: startYearMonth,
        ),
      );

      final installmentAmount = totalAmount / installmentCount;
      final startYM = YearMonth.parse(startYearMonth);

      final installments = List.generate(installmentCount, (i) {
        final ym = startYM.addMonths(i);
        return InstallmentsTableCompanion.insert(
          purchaseId: purchaseId,
          yearMonth: ym.toKey(),
          amount: installmentAmount,
        );
      });

      await _db.installmentsDao.insertInstallments(installments);
    });
  }

  Future<void> deletePurchase(int purchaseId) async {
    await _db.transaction(() async {
      await _db.installmentsDao.deleteInstallmentsByPurchase(purchaseId);
      await _db.purchasesDao.deletePurchase(purchaseId);
    });
  }

  Future<Map<String, double>> getMonthlyTotals({int months = 12}) async {
    final result = <String, double>{};
    final startYM = YearMonth.now();

    for (var i = 0; i < months; i++) {
      final ym = startYM.addMonths(i);
      final key = ym.toKey();
      final installments = await _db.installmentsDao.getInstallmentsByMonth(key);
      result[key] = installments.fold(0.0, (sum, inst) => sum + inst.amount);
    }

    return result;
  }

  Future<List<({String description, double amount, int installmentNumber, int installmentCount})>> getMonthBreakdown({
    required int cardId,
    required String yearMonth,
  }) async {
    final purchases = await _db.purchasesDao.getPurchasesByCard(cardId);
    final result = <({String description, double amount, int installmentNumber, int installmentCount})>[];
    for (final p in purchases) {
      final start = YearMonth.parse(p.startYearMonth);
      final selected = YearMonth.parse(yearMonth);
      final endKey = start.addMonths(p.installmentCount - 1).toKey();
      if (yearMonth.compareTo(p.startYearMonth) >= 0 &&
          yearMonth.compareTo(endKey) <= 0) {
        final number =
            (selected.year - start.year) * 12 + (selected.month - start.month) + 1;
        result.add((
          description: p.description,
          amount: p.totalAmount / p.installmentCount,
          installmentNumber: number,
          installmentCount: p.installmentCount,
        ));
      }
    }
    return result;
  }

  Future<Map<String, double>> getMonthlyTotalsForCard(int cardId, {int months = 12}) async {
    final result = <String, double>{};
    final startYM = YearMonth.now();
    final purchases = await _db.purchasesDao.getPurchasesByCard(cardId);
    final purchaseIds = purchases.map((p) => p.id).toSet();

    for (var i = 0; i < months; i++) {
      final ym = startYM.addMonths(i);
      final key = ym.toKey();
      final installments = await _db.installmentsDao.getInstallmentsByMonth(key);
      final cardTotal = installments
          .where((inst) => purchaseIds.contains(inst.purchaseId))
          .fold(0.0, (sum, inst) => sum + inst.amount);
      result[key] = cardTotal;
    }

    return result;
  }
}

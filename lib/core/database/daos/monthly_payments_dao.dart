import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/monthly_payments_table.dart';

part 'monthly_payments_dao.g.dart';

@DriftAccessor(tables: [MonthlyPaymentsTable])
class MonthlyPaymentsDao extends DatabaseAccessor<AppDatabase>
    with _$MonthlyPaymentsDaoMixin {
  MonthlyPaymentsDao(super.db);

  Future<MonthlyPaymentData?> getPayment(int cardId, String yearMonth) =>
      (select(monthlyPaymentsTable)
            ..where((t) =>
                t.cardId.equals(cardId) & t.yearMonth.equals(yearMonth)))
          .getSingleOrNull();

  Future<void> upsertPayment(int cardId, String yearMonth, double amount) async {
    await (delete(monthlyPaymentsTable)
          ..where((t) =>
              t.cardId.equals(cardId) & t.yearMonth.equals(yearMonth)))
        .go();
    await into(monthlyPaymentsTable).insert(
      MonthlyPaymentsTableCompanion.insert(
        cardId: cardId,
        yearMonth: yearMonth,
        amountPaid: amount,
      ),
    );
  }

  Future<void> deletePayment(int cardId, String yearMonth) =>
      (delete(monthlyPaymentsTable)
            ..where((t) =>
                t.cardId.equals(cardId) & t.yearMonth.equals(yearMonth)))
          .go();
}

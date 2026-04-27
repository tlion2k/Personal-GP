import '../../../core/database/app_database.dart';

class PaymentsRepository {
  PaymentsRepository(this._db);
  final AppDatabase _db;

  Future<MonthlyPaymentData?> getPayment(int cardId, String yearMonth) =>
      _db.monthlyPaymentsDao.getPayment(cardId, yearMonth);

  Future<void> upsertPayment(int cardId, String yearMonth, double amount) =>
      _db.monthlyPaymentsDao.upsertPayment(cardId, yearMonth, amount);

  Future<void> deletePayment(int cardId, String yearMonth) =>
      _db.monthlyPaymentsDao.deletePayment(cardId, yearMonth);
}

import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';

class CardsRepository {
  CardsRepository(this._db);
  final AppDatabase _db;

  Stream<List<CardData>> watchCards() => _db.cardsDao.watchAllCards();

  Future<List<CardData>> getCards() => _db.cardsDao.getAllCards();

  Future<CardData?> getCardById(int id) => _db.cardsDao.getCardById(id);

  Future<void> setDefaultCard(int id) => _db.cardsDao.setDefaultCard(id);

  Future<int> addCard({
    required String name,
    required String currency,
    required int closingDay,
    required int paymentDay,
    required String colorHex,
    double? limitAmount,
  }) async {
    final existing = await _db.cardsDao.getAllCards();
    return _db.cardsDao.insertCard(
      CardsTableCompanion.insert(
        name: name,
        currency: currency,
        closingDay: closingDay,
        paymentDay: paymentDay,
        colorHex: colorHex,
        limitAmount: Value(limitAmount),
        isDefault: Value(existing.isEmpty),
      ),
    );
  }

  Future<bool> updateCard(CardData card) => _db.cardsDao.updateCard(
        CardsTableCompanion(
          id: Value(card.id),
          name: Value(card.name),
          currency: Value(card.currency),
          closingDay: Value(card.closingDay),
          paymentDay: Value(card.paymentDay),
          colorHex: Value(card.colorHex),
          limitAmount: Value(card.limitAmount),
          isDefault: Value(card.isDefault),
        ),
      );

  Future<void> deleteCard(int id) async {
    await _db.transaction(() async {
      final card = await _db.cardsDao.getCardById(id);
      final wasDefault = card?.isDefault ?? false;

      final purchases = await _db.purchasesDao.getPurchasesByCard(id);
      for (final p in purchases) {
        await _db.installmentsDao.deleteInstallmentsByPurchase(p.id);
        await _db.purchasesDao.deletePurchase(p.id);
      }
      await _db.cardsDao.deleteCard(id);

      if (wasDefault) {
        final remaining = await _db.cardsDao.getAllCards();
        if (remaining.isNotEmpty) {
          await _db.cardsDao.setDefaultCard(remaining.first.id);
        }
      }
    });
  }
}

import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/cards_table.dart';

part 'cards_dao.g.dart';

@DriftAccessor(tables: [CardsTable])
class CardsDao extends DatabaseAccessor<AppDatabase> with _$CardsDaoMixin {
  CardsDao(super.db);

  Stream<List<CardData>> watchAllCards() =>
      (select(cardsTable)
            ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
          .watch();

  Future<List<CardData>> getAllCards() => select(cardsTable).get();

  Future<CardData?> getCardById(int id) =>
      (select(cardsTable)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> insertCard(CardsTableCompanion entry) =>
      into(cardsTable).insert(entry);

  Future<bool> updateCard(CardsTableCompanion entry) =>
      update(cardsTable).replace(entry);

  Future<int> deleteCard(int id) =>
      (delete(cardsTable)..where((t) => t.id.equals(id))).go();
}

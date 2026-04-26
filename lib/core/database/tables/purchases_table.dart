import 'package:drift/drift.dart';
import 'cards_table.dart';

@DataClassName('PurchaseData')
class PurchasesTable extends Table {
  @override
  String get tableName => 'purchases';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(CardsTable, #id)();
  TextColumn get description => text().withLength(min: 1, max: 200)();
  RealColumn get totalAmount => real()();
  IntColumn get installmentCount => integer()();
  TextColumn get startYearMonth => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

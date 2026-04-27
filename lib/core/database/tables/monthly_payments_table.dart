import 'package:drift/drift.dart';
import 'cards_table.dart';

@DataClassName('MonthlyPaymentData')
class MonthlyPaymentsTable extends Table {
  @override
  String get tableName => 'monthly_payments';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(CardsTable, #id)();
  TextColumn get yearMonth => text()();
  RealColumn get amountPaid => real()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {cardId, yearMonth},
      ];
}

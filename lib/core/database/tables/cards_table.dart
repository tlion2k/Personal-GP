import 'package:drift/drift.dart';

@DataClassName('CardData')
class CardsTable extends Table {
  @override
  String get tableName => 'cards';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  IntColumn get closingDay => integer()();
  IntColumn get paymentDay => integer()();
  TextColumn get colorHex => text()();
  RealColumn get limitAmount => real().nullable()();
  BoolColumn get isDefault =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

import 'package:drift/drift.dart';
import 'purchases_table.dart';

@DataClassName('InstallmentData')
class InstallmentsTable extends Table {
  @override
  String get tableName => 'installments';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get purchaseId => integer().references(PurchasesTable, #id)();
  TextColumn get yearMonth => text()();
  RealColumn get amount => real()();
  BoolColumn get paid => boolean().withDefault(const Constant(false))();
}

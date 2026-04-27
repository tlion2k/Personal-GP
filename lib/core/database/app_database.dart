import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/cards_table.dart';
import 'tables/purchases_table.dart';
import 'tables/installments_table.dart';
import 'tables/monthly_payments_table.dart';
import 'daos/cards_dao.dart';
import 'daos/purchases_dao.dart';
import 'daos/installments_dao.dart';
import 'daos/monthly_payments_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [CardsTable, PurchasesTable, InstallmentsTable, MonthlyPaymentsTable],
  daos: [CardsDao, PurchasesDao, InstallmentsDao, MonthlyPaymentsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openDatabase());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(cardsTable, cardsTable.limitAmount);
          }
          if (from < 3) {
            await customStatement(
              'ALTER TABLE cards ADD COLUMN is_default INTEGER NOT NULL DEFAULT 0',
            );
            await customStatement(
              'UPDATE cards SET is_default = 1 WHERE id = '
              '(SELECT id FROM cards ORDER BY created_at ASC LIMIT 1)',
            );
          }
          if (from < 4) {
            await m.createTable(monthlyPaymentsTable);
          }
        },
      );
}

QueryExecutor _openDatabase() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'personal_gp.db'));
    return NativeDatabase.createInBackground(file);
  });
}

import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/cards_table.dart';
import 'tables/purchases_table.dart';
import 'tables/installments_table.dart';
import 'daos/cards_dao.dart';
import 'daos/purchases_dao.dart';
import 'daos/installments_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [CardsTable, PurchasesTable, InstallmentsTable],
  daos: [CardsDao, PurchasesDao, InstallmentsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openDatabase());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // Added limitAmount (cupo) to cards
            await m.addColumn(cardsTable, cardsTable.limitAmount);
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

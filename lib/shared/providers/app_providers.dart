import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/database/app_database.dart';
import '../../core/demo/demo_data_service.dart';
import '../../core/security/auth_service.dart';
import '../../features/cards/data/cards_repository.dart';
import '../../features/payments/data/payments_repository.dart';
import '../../features/purchases/data/purchases_repository.dart';

// Theme
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system) {
    _load();
  }

  static const _key = 'theme_mode';
  final _storage = const FlutterSecureStorage();

  Future<void> _load() async {
    final val = await _storage.read(key: _key);
    if (val == 'light') {
      state = ThemeMode.light;
    } else if (val == 'dark') {
      state = ThemeMode.dark;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await _storage.write(key: _key, value: mode.name);
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
  (ref) => ThemeModeNotifier(),
);

// Default card — derived from DB (isDefault flag, sorted first by DAO)
final defaultCardProvider = Provider<CardData?>((ref) {
  final cards = ref.watch(cardsStreamProvider).valueOrNull ?? [];
  if (cards.isEmpty) return null;
  return cards.firstWhere((c) => c.isDefault, orElse: () => cards.first);
});

// Auth
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

// Database — set to non-null after successful authentication
final dbProvider = StateProvider<AppDatabase?>((ref) => null);

// Repositories
final cardsRepositoryProvider = Provider<CardsRepository?>((ref) {
  final db = ref.watch(dbProvider);
  if (db == null) return null;
  return CardsRepository(db);
});

final purchasesRepositoryProvider = Provider<PurchasesRepository?>((ref) {
  final db = ref.watch(dbProvider);
  if (db == null) return null;
  return PurchasesRepository(db);
});

// Cards stream
final cardsStreamProvider = StreamProvider<List<CardData>>((ref) {
  final repo = ref.watch(cardsRepositoryProvider);
  if (repo == null) return const Stream.empty();
  return repo.watchCards();
});

// Purchases stream per card
final purchasesStreamProvider =
    StreamProvider.family<List<PurchaseData>, int>((ref, cardId) {
  final db = ref.watch(dbProvider);
  if (db == null) return const Stream.empty();
  return db.purchasesDao.watchPurchasesByCard(cardId);
});

// Monthly totals (next 12 months, all cards)
final monthlyTotalsProvider = FutureProvider<Map<String, double>>((ref) async {
  final repo = ref.watch(purchasesRepositoryProvider);
  if (repo == null) return {};
  return repo.getMonthlyTotals();
});

// Breakdown of purchases contributing to a specific month for a card
final monthBreakdownProvider = FutureProvider.family<
    List<({String description, double amount, int installmentNumber, int installmentCount})>,
    ({int cardId, String yearMonth})>((ref, params) async {
  final repo = ref.watch(purchasesRepositoryProvider);
  if (repo == null) return [];
  return repo.getMonthBreakdown(
    cardId: params.cardId,
    yearMonth: params.yearMonth,
  );
});

// Monthly totals per card
final monthlyTotalsForCardProvider =
    FutureProvider.family<Map<String, double>, int>((ref, cardId) async {
  final repo = ref.watch(purchasesRepositoryProvider);
  if (repo == null) return {};
  return repo.getMonthlyTotalsForCard(cardId);
});

// Payments repository
final paymentsRepositoryProvider = Provider<PaymentsRepository?>((ref) {
  final db = ref.watch(dbProvider);
  if (db == null) return null;
  return PaymentsRepository(db);
});

// Payment for a specific card+month
final monthlyPaymentProvider = FutureProvider.family<
    MonthlyPaymentData?,
    ({int cardId, String yearMonth})>((ref, params) async {
  final repo = ref.watch(paymentsRepositoryProvider);
  if (repo == null) return null;
  return repo.getPayment(params.cardId, params.yearMonth);
});

// Demo data
final demoDataServiceProvider = Provider<DemoDataService?>((ref) {
  final db = ref.watch(dbProvider);
  if (db == null) return null;
  return DemoDataService(db);
});

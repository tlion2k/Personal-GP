import '../database/app_database.dart';
import '../../features/cards/data/cards_repository.dart';
import '../../features/purchases/data/purchases_repository.dart';
import '../../shared/extensions/year_month.dart';

class DemoDataService {
  DemoDataService(this._db);
  final AppDatabase _db;

  Future<void> seed() async {
    final cards = CardsRepository(_db);
    final purchases = PurchasesRepository(_db);
    final now = YearMonth.now();

    // ── Tarjeta 1: Visa BCI ─────────────────────────────────────────────
    // Escenario: deuda alta y sostenida — compras grandes en muchas cuotas
    final bci = await cards.addCard(
      name: 'Visa BCI',
      currency: 'CLP',
      closingDay: 25,
      paymentDay: 5,
      colorHex: '#3B82F6',
      limitAmount: 2000000,
    );

    // MacBook — empezó hace 6 meses, 24 cuotas → pesa en todos los meses futuros
    await purchases.addPurchase(
      cardId: bci,
      description: 'MacBook Pro',
      totalAmount: 1200000,
      installmentCount: 24,
      startYearMonth: now.addMonths(-6).toKey(),
    );

    // iPhone — empezó hace 3 meses, termina en 9 meses más
    await purchases.addPurchase(
      cardId: bci,
      description: 'iPhone 15',
      totalAmount: 800000,
      installmentCount: 12,
      startYearMonth: now.addMonths(-3).toKey(),
    );

    // Smart TV — empieza este mes, termina en 6 meses → crea pico inicial
    await purchases.addPurchase(
      cardId: bci,
      description: 'Smart TV Samsung 65"',
      totalAmount: 400000,
      installmentCount: 6,
      startYearMonth: now.toKey(),
    );

    // ── Tarjeta 2: Mastercard Santander ─────────────────────────────────
    // Escenario: deuda mixta — mes actual pesado, se alivia rápido
    final santander = await cards.addCard(
      name: 'Mastercard Santander',
      currency: 'CLP',
      closingDay: 15,
      paymentDay: 25,
      colorHex: '#EF4444',
      limitAmount: 1500000,
    );

    // Netflix anual — recurrente, bajo monto, larga duración
    await purchases.addPurchase(
      cardId: santander,
      description: 'Netflix (anual)',
      totalAmount: 96000,
      installmentCount: 12,
      startYearMonth: now.addMonths(-2).toKey(),
    );

    // Ropa temporada — empezó el mes pasado, termina pronto
    await purchases.addPurchase(
      cardId: santander,
      description: 'Ropa temporada',
      totalAmount: 180000,
      installmentCount: 3,
      startYearMonth: now.addMonths(-1).toKey(),
    );

    // Supermercado — contado, solo pesa este mes
    await purchases.addPurchase(
      cardId: santander,
      description: 'Supermercado',
      totalAmount: 85000,
      installmentCount: 1,
      startYearMonth: now.toKey(),
    );

    // ── Tarjeta 3: American Express ──────────────────────────────────────
    // Escenario: USD, suscripciones pequeñas y constantes
    final amex = await cards.addCard(
      name: 'American Express',
      currency: 'USD',
      closingDay: 1,
      paymentDay: 15,
      colorHex: '#10B981',
      limitAmount: 5000,
    );

    await purchases.addPurchase(
      cardId: amex,
      description: 'Adobe Creative Cloud',
      totalAmount: 600,
      installmentCount: 12,
      startYearMonth: now.addMonths(-1).toKey(),
    );

    await purchases.addPurchase(
      cardId: amex,
      description: 'Spotify Premium',
      totalAmount: 120,
      installmentCount: 12,
      startYearMonth: now.toKey(),
    );

    // ── Tarjeta 4: CMR Falabella ─────────────────────────────────────────
    // Escenario: tarjeta libre — sin compras activas
    await cards.addCard(
      name: 'CMR Falabella',
      currency: 'CLP',
      closingDay: 20,
      paymentDay: 1,
      colorHex: '#8B5CF6',
      limitAmount: 500000,
    );
  }
}

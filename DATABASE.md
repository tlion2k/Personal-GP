# Personal GP — Esquema de Base de Datos

Versión actual del esquema: **v4**
Motor: SQLite vía Drift ORM
Ubicación en el dispositivo: `getApplicationDocumentsDirectory()/personal_gp.db`

---

## Diagrama de relaciones

```
┌─────────────────────────────────────┐
│              cards                  │
│─────────────────────────────────────│
│ id              INTEGER  PK AUTO    │
│ name            TEXT     NOT NULL   │
│ currency        TEXT(3)  NOT NULL   │  ← "CLP", "USD", "EUR"
│ closing_day     INTEGER  NOT NULL   │  ← 1–28
│ payment_day     INTEGER  NOT NULL   │  ← 1–28
│ color_hex       TEXT     NOT NULL   │  ← "#3B82F6"
│ limit_amount    REAL     NULL       │  ← cupo, opcional
│ is_default      INTEGER  NOT NULL   │  ← 0 / 1 (bool)
│ created_at      TEXT     NOT NULL   │  ← ISO 8601
└──────────────┬──────────────────────┘
               │ 1
               │
               │ N
┌──────────────▼──────────────────────┐
│            purchases                │
│─────────────────────────────────────│
│ id              INTEGER  PK AUTO    │
│ card_id         INTEGER  FK→cards   │
│ description     TEXT     NOT NULL   │  ← máx 200 chars
│ total_amount    REAL     NOT NULL   │
│ installment_count INTEGER NOT NULL  │  ← cuotas totales
│ start_year_month TEXT    NOT NULL   │  ← "2026-04"
│ created_at      TEXT     NOT NULL   │
└──────────────┬──────────────────────┘
               │ 1
               │
               │ N (generadas automáticamente al crear compra)
┌──────────────▼──────────────────────┐
│           installments              │
│─────────────────────────────────────│
│ id              INTEGER  PK AUTO    │
│ purchase_id     INTEGER  FK→purchases│
│ year_month      TEXT     NOT NULL   │  ← "2026-05"
│ amount          REAL     NOT NULL   │  ← total / cuotas
│ paid            INTEGER  NOT NULL   │  ← 0 / 1 (bool, reservado)
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│         monthly_payments            │
│─────────────────────────────────────│
│ id              INTEGER  PK AUTO    │
│ card_id         INTEGER  FK→cards   │
│ year_month      TEXT     NOT NULL   │  ← "2026-04"
│ amount_paid     REAL     NOT NULL   │
│ created_at      TEXT     NOT NULL   │
│                                     │
│ UNIQUE (card_id, year_month)        │  ← un pago por tarjeta/mes
└─────────────────────────────────────┘
```

---

## Descripción de tablas

### `cards` — Tarjetas de crédito/débito
Una fila por tarjeta registrada. La tarjeta con `is_default = 1` aparece primero en todos los listados y en el dashboard principal.

| Campo | Descripción |
|---|---|
| `name` | Nombre libre, máx 22 caracteres en UI |
| `currency` | Código ISO 4217 (`CLP`, `USD`, `EUR`, `ARS`, `MXN`, `BRL`) |
| `closing_day` | Día de cierre del período de compras |
| `payment_day` | Día límite de pago para evitar intereses |
| `limit_amount` | Cupo disponible. Si es NULL no se muestra la barra de uso |
| `is_default` | Solo una tarjeta puede ser default. Se mantiene por DAO con UPDATE+WHERE |

---

### `purchases` — Compras en cuotas
Una fila por compra registrada. Al insertar una compra, se generan automáticamente N filas en `installments` (una por cuota).

| Campo | Descripción |
|---|---|
| `installment_count` | Número de cuotas (1 = contado) |
| `start_year_month` | Mes de la primera cuota en formato `YYYY-MM` |
| `total_amount` | Monto total de la compra |

La cuota mensual = `total_amount / installment_count`

---

### `installments` — Cuotas (auto-generadas)
**No se insertan manualmente.** Se crean en transacción al guardar una compra.
Una fila por mes que esa compra genera deuda.

| Campo | Descripción |
|---|---|
| `year_month` | Mes al que corresponde esta cuota (`YYYY-MM`) |
| `amount` | Monto de esta cuota (`total / count`) |
| `paid` | Reservado para uso futuro — actualmente siempre `0` |

Ejemplo: compra de $600.000 en 3 cuotas desde ABR 2026 genera:
```
purchase_id=5, year_month="2026-04", amount=200000
purchase_id=5, year_month="2026-05", amount=200000
purchase_id=5, year_month="2026-06", amount=200000
```

---

### `monthly_payments` — Pagos mensuales registrados
Opcional. El usuario registra cuánto pagó en un mes para ver el saldo pendiente.
Máximo una fila por `(card_id, year_month)` — constraint UNIQUE en la tabla.

| Campo | Descripción |
|---|---|
| `year_month` | Mes del pago |
| `amount_paid` | Monto pagado (puede ser parcial o total) |

---

## Historial de migraciones

| Versión | Cambio |
|---|---|
| v1 | Tablas iniciales: `cards`, `purchases`, `installments` |
| v2 | `cards.limit_amount` — cupo de tarjeta (nullable REAL) |
| v3 | `cards.is_default` — tarjeta principal (INTEGER NOT NULL DEFAULT 0) |
| v4 | Nueva tabla `monthly_payments` — seguimiento de pagos parciales |

---

## Datos en memoria (no persisten al cerrar la app)

Los siguientes datos existen solo en RAM durante la sesión activa:

| Dato | Dónde vive | Se pierde al... |
|---|---|---|
| Resultados de simulación | `SimulationScreen` state | Salir de la pantalla / cerrar app |
| Mes seleccionado en el scroll | `_MonthCardsWidgetState` | Navegar fuera del dashboard |
| Cache de providers Riverpod | FutureProvider cache | Cerrar app / `ref.invalidate()` |
| Estado de autenticación (`dbProvider`) | `StateProvider<AppDatabase?>` | Cerrar app — requiere PIN al reabrir |
| Selección de tarjeta en simulación | `SimulationScreen` state | Salir de la pantalla |

---

## Datos en almacenamiento seguro (`flutter_secure_storage`)

Persisten entre sesiones, cifrados por el sistema operativo:

| Clave | Contenido |
|---|---|
| `pin_hash` | Hash del PIN del usuario |
| `db_key` | Clave de cifrado de la BD (derivada del PIN) |
| `theme_mode` | Preferencia de tema (`light` / `dark` / `system`) |

---

## Notas de integridad

- Eliminar una tarjeta elimina en cascada sus compras, cuotas e historial de pagos (transacción en `CardsRepository.deleteCard`)
- Eliminar una compra elimina en cascada sus cuotas (transacción en `PurchasesRepository.deletePurchase`)
- La tarjeta default se reasigna automáticamente si se elimina la que era default
- Los montos se almacenan como `REAL` (double) — sin conversión de moneda entre tarjetas

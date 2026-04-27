# ROADMAP DEFINITIVO — Personal GP

## Visión del Producto

Una **herramienta de ingeniería financiera personal** que te permite:

* Visualizar deuda futura antes de gastar
* Tomar decisiones antes de actuar
* Mantener control total sin depender de ninguna nube

> "Antes de gastar, entiende tu futuro."

---

# PRINCIPIOS

* Local-first — sin nube, nunca
* Privacidad real: los datos nunca salen de tus dispositivos
* Android = fuente de verdad
* Windows = cliente de visualización y lectura
* Visualización por sobre números crudos
* Decisión antes de acción
* Uso personal — no construido para distribución

---

# DECISIONES TÉCNICAS

| Capa | Elección | Razón |
|---|---|---|
| Móvil | Flutter (Android) | Mismo codebase compartido con escritorio |
| Escritorio | Flutter (Windows) | App nativa, sin web, comparte toda la lógica |
| Base de datos | Isar | Funciona nativo en Android + Windows, rápido, mantenido activamente |
| Cifrado | AES-256 integrado en Isar + clave derivada del PIN | Simple, sin paquetes extra, cifrado real |
| Sync local | `flutter_nsd` + TCP | mDNS confiable en ambas plataformas, móvil como maestro |
| Gestión de estado | Riverpod | Menos boilerplate que Bloc, seguridad en tiempo de compilación |
| Versión Flutter | 3.34.x (estable) | Evitar regresiones de rendimiento en Windows 3.35+ |

### Detalle del cifrado
Isar se abre con una clave de cifrado derivada del PIN del usuario usando PBKDF2.
Ningún dato se almacena en texto plano. El PIN nunca sale del dispositivo.
Base64 NO se usa como cifrado — solo se utiliza para codificar datos durante el sync local (su uso correcto).

### Monedas
Cada registro almacena `monto` (double) + `moneda` (string: "CLP", "USD", "EUR", etc.).
Sin conversión de tipos de cambio — los montos se guardan tal como se ingresan.

---

# SISTEMA DE DISEÑO

## Claro
* Fondo: `#FFFFFF`
* Cards: `#F8FAFC`
* Texto: `#0F172A`
* Secundario: `#64748B`
* Acento: `#F97316`
* Bordes: `#E5E7EB`

## Oscuro
* Fondo: `#0B0F19`
* Cards: `#111827`
* Texto: `#F9FAFB`
* Secundario: `#9CA3AF`
* Acento: `#F97316`
* Bordes: `#1F2937`

## Estados
* Éxito: verde
* Advertencia: amarillo
* Peligro: rojo

## Reglas
* Naranja = acción e interacción únicamente
* No usar naranja en texto largo
* Usar para botones, gráficos y destacados

---

# NAVEGACIÓN

## Pestañas inferiores (Android)
* Inicio
* Simulación
* Configuración

## FAB
* Solo en pantalla de Inicio
* Abre flujo de "agregar compra"
* No intrusivo

---

# ETAPA 1 — CORE MÓVIL (Android) ✅ COMPLETA

## Modelo de datos implementado (esquema v3)

| Tabla | Descripción |
|---|---|
| `cards` | Tarjetas con nombre, moneda, cupo, días de cierre/pago, color, is_default |
| `purchases` | Compras en cuotas vinculadas a una tarjeta |
| `installments` | Cuotas auto-generadas al crear una compra (1 fila por mes) |

## Lo que se construyó

* CRUD completo de tarjetas (agregar / editar / eliminar con cascada)
* CRUD completo de compras en cuotas
* Dashboard con tarjeta principal, deuda del mes y proyección 12 meses
* Scroll de meses con barra de carga visual (ABR, MAY, JUN...)
* Detalle de mes con desglose por compra y cuota X de Y
* Detalle de tarjeta con listado de compras activas
* Tarjeta por defecto en BD (is_default), no en almacenamiento externo
* Límite de 22 caracteres en nombre de tarjeta con contador
* Montos sin símbolo de moneda — se muestra código ISO (CLP, USD)
* Disponible = límite − deuda mostrado en banner y lista de tarjetas
* Datos de prueba cargables desde Ajustes (4 tarjetas, 9 compras, escenarios variados)
* Modo claro / oscuro / sistema
* PIN + biometría (huella dactilar)
* BD SQLite cifrada con AES-256 derivado del PIN

## Definición de Terminado
- [x] Se puede agregar una tarjeta con nombre, moneda, día de cierre y día de pago
- [x] Se puede registrar una compra en cuotas y verla dividida en montos mensuales
- [x] El dashboard muestra la deuda proyectada por mes para los próximos 12 meses
- [x] Los datos persisten después de cerrar la app
- [x] El PIN bloquea el acceso al reabrir

---

# ETAPA 2 — SIMULACIÓN + PAGOS 🔄 EN PROGRESO

## Simulación (implementada)

**Entrada:**
* Monto total
* Número de cuotas (dropdown)
* Tarjeta destino (selector)

**Procesamiento:**
* Corre en memoria — nada se guarda ni se modifica en BD
* Calcula deuda real por mes de la tarjeta seleccionada
* Suma la cuota mensual simulada a cada mes afectado

**Salida:**
* Tabla mes a mes: Actual | Con compra | Diferencia
* Total adicional acumulado durante las cuotas
* Lista de todas las tarjetas con cupo disponible y check/X si cabe la cuota

## Seguimiento de pagos (implementado)

Nueva tabla `monthly_payments` (esquema v4):
* El usuario registra cuánto pagó en cada mes por tarjeta
* Dashboard muestra: Pagado / Pendiente / Al día
* Pago parcial informa al usuario el saldo restante del mes
* Un pago por tarjeta/mes (UNIQUE constraint) — se puede editar

## Pendiente en esta etapa
- [ ] Pagos recurrentes / suscripciones (Netflix, Spotify — sin fecha de término fija)

## Definición de Terminado
- [x] Se puede ingresar monto + cuotas + tarjeta sin guardar nada
- [x] Se ve la tabla de impacto mes a mes con delta por mes
- [x] Se ven las tarjetas disponibles con check de capacidad
- [x] Cerrar la simulación vuelve al estado anterior sin cambios guardados
- [x] Se puede registrar un pago parcial o total del mes
- [ ] Pagos recurrentes sin fecha de fin

---

# ETAPA 3 — ESCRITORIO (Windows)

## Plataforma
* App nativa Flutter para Windows
* Solo una ventana
* Flutter 3.41.6

## Capacidades
* Ver todas las tarjetas y compras (modo lectura principal)
* Agregar / editar compras básicas (escritorio como entrada secundaria)
* Mismo sistema de diseño que el móvil

## Limitaciones
* Sin simulación en escritorio en esta etapa
* Sin PIN / biometría (la sesión de Windows se asume segura)
* El escritorio lee datos sincronizados — si no hay sync, muestra el último estado sincronizado

## Definición de Terminado
- [ ] La app de Windows abre y muestra todas las tarjetas y compras del último sync
- [ ] Se puede agregar una nueva compra desde el escritorio
- [ ] La UI respeta el sistema de diseño del móvil (colores, tipografía, layout de cards)

---

# ETAPA 4 — SYNC LOCAL

## Descubrimiento
* `flutter_nsd` para broadcasting mDNS en servicio (Android) y descubrimiento (Windows)
* Android transmite un servicio nombrado en la WiFi local
* Windows lo detecta automáticamente

## Emparejamiento
* La primera conexión requiere un código de 6 dígitos mostrado en el móvil
* El código expira a los 60 segundos
* Los dispositivos emparejados se recuerdan

## Protocolo de sync
* El móvil es siempre el maestro — los datos del móvil sobreescriben el escritorio
* Transferencia vía TCP en red local
* Los datos se codifican en Base64 durante la transferencia (codificación, no cifrado)
* Sync completo en cada conexión (sin sync incremental en esta etapa)

## Estados
| Estado | Significado |
|---|---|
| SINCRONIZADO | El escritorio coincide con el móvil |
| DESACTUALIZADO | El último sync fue hace más de 24 horas |
| DESCONECTADO | No se encuentra el móvil en la red |

## Protección
* Backup automático de datos del escritorio antes de cualquier sobreescritura
* El backup se guarda como un único archivo `.gpbackup`

## Definición de Terminado
- [ ] El escritorio encuentra el teléfono Android automáticamente en la misma WiFi
- [ ] La primera conexión requiere código de emparejamiento confirmado en el móvil
- [ ] Después del sync, todos los datos del móvil aparecen en el escritorio con estado SINCRONIZADO
- [ ] Se crea un archivo de backup antes de cada sobreescritura

---

# ETAPA 5 — SYNC AVANZADO

* Comparación de snapshots (detección de cambios por hash)
* Detección de conflictos con comparación por timestamp
* UI de resolución selectiva de conflictos
* Sync incremental (solo registros modificados)

> Nota: Solo necesario si el sync completo de la Etapa 4 se vuelve lento con grandes volúmenes de datos.

---

# ETAPA 6 — SEGURIDAD

* Archivos de backup cifrados (no exportación plana)
* Transferencia cifrada durante sync (TLS o AES sobre TCP)
* Tiempo de sesión (auto-bloqueo después de X minutos)
* Exportar snapshot cifrado para backup manual

---

# ETAPA 7 — INTEGRIDAD

* Validaciones en todos los campos financieros
* Detección de huérfanos (cuotas sin compra asociada)
* Verificación automática de integridad al iniciar la app
* Recuperación desde base de datos Isar corrupta usando backup

---

# ETAPA 8 — METAS

## Entidad: Meta (Goal)
| Campo | Tipo | Notas |
|---|---|---|
| id | auto | |
| nombre | string | ej. "Notebook nuevo" |
| monto_objetivo | double | |
| moneda | string | |
| contribucion_mensual | double | |
| creado_en | datetime | |

## Lógica
* Calcular meses para alcanzar la meta con la contribución mensual dada
* Mostrar fecha estimada de cumplimiento

## Integración con simulación
* Al simular una compra, mostrar el impacto en metas activas (cuánto se retrasa)

## Definición de Terminado
- [ ] Se puede crear una meta con monto objetivo y contribución mensual
- [ ] Se ve la fecha estimada de cumplimiento
- [ ] La pantalla de simulación muestra cuánto se atrasa una meta activa con la nueva compra

---

# ETAPA 9 — IA (FUTURO)

* Categorización automática de gastos
* Análisis de patrones de gasto mensual
* Recomendaciones personalizadas
* Sugerencias de optimización

> Requiere datos históricos suficientes. Solo tiene sentido después de 6+ meses de uso real. Sin fecha definida.

---

# FUNCIONALIDADES ELIMINADAS

## Lectura de correos (era Etapa 9 original)
**Eliminada permanentemente.**
- Requiere permisos de email invasivos (Android los restringe severamente)
- Las políticas del Play Store hacen esto riesgoso para distribución
- Contradice el principio de privacidad del proyecto
- El ingreso manual mantiene los datos limpios e intencionales

---

# DEFINICIÓN DE MVP

El MVP real se alcanza cuando todo lo siguiente es verdad:

* [ ] App Android: agregar tarjetas, agregar compras en cuotas, ver dashboard de deuda mensual
* [ ] Simulación funciona en memoria: muestra el impacto antes de confirmar
* [ ] Protección por PIN + biometría activa
* [ ] Los datos sobreviven reinstalación (Isar persiste)
* [ ] Navegación clara (3 pestañas: Inicio, Simulación, Configuración)

El escritorio y el sync NO son requeridos para el MVP.

---

# EVALUACIÓN DE COMPLEJIDAD

## Imprescindible (construir primero)
* Core Móvil — Etapa 1
* Simulación — Etapa 2

## Importante pero después del MVP
* Escritorio — Etapa 3
* Sync local — Etapa 4
* Seguridad — Etapa 6

## Avanzado (sin fecha)
* Sync avanzado — Etapa 5
* Integridad — Etapa 7
* Metas — Etapa 8
* IA — Etapa 9

---

# ESTRATEGIA

* Construir una etapa a la vez
* Validar con uso real diario antes de pasar a la siguiente etapa
* No comenzar el sync antes de que la app móvil sea estable por al menos 2 semanas
* El escritorio es una herramienta de visualización — no dejar que bloquee el progreso móvil

---

# NOTA FINAL

> "Una buena herramienta financiera no te muestra el pasado, te anticipa el futuro."

Esta es una herramienta personal construida para control y claridad.
Sin nube. Sin telemetría. Sin cuentas. Sin suscripciones.
Tus datos se quedan en tu hardware.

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

# ETAPA 1 — CORE MÓVIL (Android)

## Modelo de datos

### Tarjeta (Card)
| Campo | Tipo | Notas |
|---|---|---|
| id | auto | |
| nombre | string | ej. "Visa BCI" |
| moneda | string | "CLP", "USD", etc. |
| dia_cierre | int | Día del mes (1–31) |
| dia_pago | int | Día del mes (1–31) |
| color_hex | string | Color de la tarjeta en UI |

### CompraEnCuotas (InstallmentPurchase)
| Campo | Tipo | Notas |
|---|---|---|
| id | auto | |
| tarjeta_id | referencia | |
| descripcion | string | ej. "Notebook" |
| monto_total | double | |
| cantidad_cuotas | int | Número de cuotas |
| inicio_año_mes | string | Formato "2026-05" |
| creado_en | datetime | |

### Cuota (Installment) — generada automáticamente
| Campo | Tipo | Notas |
|---|---|---|
| id | auto | |
| compra_id | referencia | |
| año_mes | string | "2026-06" |
| monto | double | total / cantidad |
| pagada | bool | por defecto false |

## Lógica
* Generar cuotas automáticamente al crear una compra
* Calcular deuda mensual por tarjeta
* Calcular deuda mensual total entre todas las tarjetas
* Calcular porcentaje de uso de tarjeta (monto usado / límite)

## UI
* Dashboard de tarjetas con barras de uso
* Detalle de tarjeta con gráfico mensual (próximos 12 meses)
* Lista de compras por tarjeta

## CRUD
* Agregar / Editar / Eliminar tarjeta
* Agregar / Editar / Eliminar compra

## Seguridad
* PIN requerido al abrir la app
* Desbloqueo biométrico (huella dactilar) como alternativa
* Base de datos Isar cifrada con AES-256 derivado del PIN

## Definición de Terminado
- [ ] Se puede agregar una tarjeta con nombre, moneda, día de cierre y día de pago
- [ ] Se puede registrar una compra en cuotas y verla dividida en montos mensuales
- [ ] El dashboard muestra la deuda total por mes para los próximos 12 meses
- [ ] Los datos persisten después de cerrar la app
- [ ] El PIN bloquea el acceso al reabrir

---

# ETAPA 2 — SIMULACIÓN (FEATURE CLAVE)

## Entrada
* Monto
* Número de cuotas
* Tarjeta destino

## Procesamiento
* Corre en memoria — nada se guarda
* Calcula cómo quedaría cada mes si esta compra existiera

## Salida
* Comparación mes a mes: estado actual vs con la nueva compra
* Delta de impacto mensual por mes
* Gráfico de barras visual mostrando la diferencia
* Insight en texto simple: "Tu deuda en agosto aumentaría en $X"

## Definición de Terminado
- [ ] Se puede ingresar monto + cuotas + tarjeta sin guardar nada
- [ ] Se ve un gráfico paralelo u overlay: deuda actual vs proyectada
- [ ] Cada mes muestra el delta claramente
- [ ] Cerrar la simulación vuelve al estado anterior sin cambios guardados

---

# ETAPA 3 — ESCRITORIO (Windows)

## Plataforma
* App nativa Flutter para Windows
* Solo una ventana (evita regresiones de múltiples ventanas en Flutter 3.35+)
* Mantener Flutter 3.34.x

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

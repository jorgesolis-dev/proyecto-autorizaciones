# Modelo de datos — MVP v1.0

**Estado:** diseño implementable de referencia, pendiente de validación del motor y aprobación institucional. PostgreSQL 16+; sintaxis objetivo Prisma ORM 7 (no se afirma que sea la versión más reciente). Institución única, múltiples sedes. No SaaS multiempresa, no historia clínica, no reapertura P2.

Fuentes: `especificacion_funcional_mvp_v1.md` (secciones 2–11, RB-01 a RB-20) y `arquitectura_tecnica_mvp_v1.md` (secciones 5–9). Se inspeccionaron ambos archivos completos en el entorno. Las extensiones del diseño se marcan como propuestas, no requisitos aprobados.

## 1. Archivos

- `prisma/schema.prisma`: 44 modelos, 22 enums, 359 columnas; relaciones y tipos mapeados a PostgreSQL.
- `prisma/migrations/202612140001_initial/migration.sql`: DDL completo, 78 FK, CHECK, índices parciales, triggers, vista de bandeja. La migración SQL es la fuente de verdad de invariantes no reflejadas en Prisma.
- `prisma.config.ts`: configuración de CLI Prisma 7. Colocar junto al package.json del paquete de persistencia.
- `diccionario_datos.md`: columnas, tipos, nulos, valores por defecto, referencias, índices y enums.
- `erd.md`: cinco ERD Mermaid físicos por dominio.
- `ops/catalogs.sql`: 14 categorías y 5 roles internos sin usuarios ni datos ficticios de producción.
- `ops/roles-template.sql`: borrador de permisos DB, requiere revisión DBA, roles de login y configuración de permisos administrativos separados.
- `ops/job-claim.sql`: patrón de adquisición de jobs.
- `tests/smoke.sql`: pruebas iniciales de integridad, no ejecutadas aquí.
- `VALIDACION.md`: alcance de validación y pruebas pendientes.

## 2. Claves y relaciones

UUID internos generados con `gen_random_uuid()`; el número público se genera en la API con 10 bytes CSPRNG codificados en base32 sin padding (16 caracteres), UNIQUE y reintento ante colisión. No es secreto. `complaints.version` es contador de concurrencia; `review_revision` es contador de cambios de materialidad (clasificación, riesgo, evidencia o contexto que cambia la autorización), independiente de la versión de texto. `revision` en respuestas es número de versión por reclamo. `cycle=1` para objetivos SLA hasta implementar reapertura. No se persiste una copia de categoría/prioridad/área vigente en complaints: se consultan por índice parcial de historial activo. Todas las FK usan RESTRICT, y las compuestas evitan vincular adjuntos, respuestas, propuestas, informes o áreas de casos/sedes ajenos.

El reclamante y evento son 1:1 obligatorios al COMMIT de alta; paciente 0:1 (si distinto, obligatorio). Los casos de riesgo actual deben ingresar críticos con marcador de riesgo y alerta dentro de la transacción. Una clasificación inicial se crea incluso antes de revisión manual (regla base, autor nulo = sistema); el operador la confirma creando otra versión. No se permite borrar texto original. Las correcciones de metadatos originales se anexan como notas o mensajes con trazabilidad. Si una corrección afecta la sede original, requiere un procedimiento de corrección explícito: el MVP congela sede e identidad del agregado y no admite transferencias intersede. Las áreas y servicios se modelan por sede. La pertenencia efectiva de un empleado, capacidad del rol, alcance, consentimiento y sensibilidad no se deducen solo de FK; se validan en aplicación.

## 3. Clasificación y derivación

Al cambiar categoría/prioridad/sensibilidad: bloquear agregado, verificar versión, cerrar la clasificación actual con `ended_at`, insertar una nueva, registrar motivo, evaluar riesgo y actualizar `review_revision` si corresponde, recalcular SLA desde recepción sin resetear relojes, registrar auditoría/outbox. La asignación se considera vigente mientras `ended_at IS NULL`, no por fecha límite. Debe existir área, responsable (o cola de área) y motivo. La API valida que el usuario asignado está activo y pertenece al área, que la fecha no extiende SLA sin autorización y que las transferencias no violan sede. La aceptación, devolución y cierre conservan historial; se propone una única asignación activa. No se borran asignaciones ni se reescribe el origen; el runtime puede actualizar estado/fin únicamente mediante comandos autorizados (endurecer permisos por columna si se requiere). Informe de área, notas y mensajes son entidades separadas y append-only.

## 4. Aprobaciones y cierre

Cada texto de respuesta (también borradores) es una fila inmutable; editar crea otra revisión y hash SHA-256 del contenido canónico. `published_at` y `published_by_id` solo pueden completarse una vez. La propuesta de cierre congela resolución, causa, tipo de cierre, versión de respuesta y revisión de riesgo. No se reutiliza una aprobación de respuesta para cierre. Las decisiones son append-only, por objeto exacto y especialidad; la última decisión del ámbito prevalece (orden fecha/id; una decisión por ámbito/objeto en una transacción). El autor no aprueba su propio texto/propuesta. Un cambio material incrementa `review_revision`; cualquier aprobación de revisión anterior deja de habilitar publicación/cierre. Aprobaciones requieren `reviewer_grants` activos por sede y usuario activo; la API valida además roles/capacidades y restricciones del caso, revalida en publicación y cierre, y coordina revocaciones de permisos.

Propuesta conservadora para validar: críticos o sensibilidad sensible/crítica requieren CALIDAD; todo marcador de riesgo requiere CALIDAD adicionalmente; legal/mala praxis requiere LEGAL, riesgo clínico/seguridad/evento adverso/mala praxis CLINICA, privacidad PRIVACIDAD, discriminación/acoso RRHH. No se necesita crear un rol nuevo por especialidad. El SQL incorpora esta política mínima como defensa adicional; si la institución cambia la política debe actualizar dominio y migración de función de manera coordinada. La aplicación es autoridad de política y verifica que los marcadores requeridos estén presentes. No depender de los triggers como mecanismo de autenticación del usuario final. Rechazo y duplicados conservan motivo y vínculo; la API impide ciclos de duplicados y referencias ajenas al ámbito autorizado. Cierre ordinario manual con respuesta publicada; excepción requiere motivo y CALIDAD, autorización expresa y política vigente. Cierre por falta de respuesta solo P1 si se valida plazo, solicitud y política; no automatizado. Una resolución por caso en v1; P2 reemplazará unicidad por caso+ciclo conservando cierres previos. El estado público es una proyección explícita del interno, no un acceso directo a tablas.

## 5. Concurrencia y transacción

Cada comando crítico: BEGIN; SELECT ... FOR UPDATE de complaints; comparar versión esperada; revalidar RBAC+ABAC y reglas; persistir entidades hijas, actualizar agregado con `version=version+1`, insertar auditoría y outbox; COMMIT. No ejecutar efectos remotos dentro de la transacción. La API debe hacer cumplir este protocolo para **todas** las escrituras del agregado; los triggers por sí solos no serializan todas las escrituras hijas, ni garantizan auditoría completa. Si una actualización no afecta el material de revisión, conservar `review_revision`. En conflicto devolver HTTP 409; reintentar de forma acotada solo errores transitorios y operaciones idempotentes. Idempotencia: ámbito derivado de sesión/actor validado, operación, hash de clave y request hash; misma clave con payload distinto devuelve 409. Registrar resultado/recurso y alta atómicamente; TTL según política. No guardar respuesta sensible entera en la tabla de idempotencia.

```sql
SELECT id,version,review_revision,status FROM complaints WHERE id=$1 FOR UPDATE;
-- evaluar versión, autorización y comando; guardar hijos antes de transicionar
UPDATE complaints SET status='DERIVADO',version=version+1,updated_at=now()
WHERE id=$1 AND version=$2 RETURNING id,version;
-- insertar audit_events/outbox_events antes de COMMIT
```

El SQL incluye una máquina de estados mínima, exige clasificación/asignación para derivar, aceptación para gestión, respuesta publicada para RESPONDIDO y resolución para CERRADO. Los casos excepcionales de reexamen de RECHAZADO y reapertura se difieren. El rechazo de una derivación retorna a revisión. El estado PENDIENTE_INFORMACION almacena `resume_status`. El cierre de una asignación vigente, objetivos pendientes y operación de cierre deben actualizarse juntos; DB no impone todas las invariantes entre hijos y padre si se elude el comando. Las fechas `updated_at` se actualizan explícitamente (no se usa @updatedAt para evitar divergencia con SQL directo).

## 6. SLA

`business_calendars` versiona zona horaria, ventanas de trabajo y feriados. No modificar un calendario ya utilizado: crear revisión. La API valida no superposición de ventanas, horas válidas, zona IANA y versión vigente. `sla_policies` tiene una política vigente por prioridad/tipo; políticas futuras se activan mediante transacción de retiro/alta (no preprogramar dos políticas sin retiro). `sla_objectives` materializa due_at, met_at, breached_at, superseded_at, cancelled_at; recalcular desde recepción y conservar evidencia anterior. Política de minutos/días hábiles define el significado exacto de día, corte, horario y feriados; se validará institucionalmente, no se inventa calendario. Nunca pausar automáticamente por espera de información.

| Prioridad | Primera respuesta | Resolución / seguimiento |
|---|---|---|
| BAJA | 3 días hábiles | 10 días hábiles |
| MEDIA | 2 días hábiles | 7 días hábiles |
| ALTA | 1440 minutos hábiles | 5 días hábiles |
| CRITICA | 240 minutos corridos, alerta inmediata | Seguimiento cada 1440 minutos corridos, sin plazo de resolución fijo |

Propuesta crítica sujeta a cobertura real. `met_at` para primera respuesta humana sustantiva; no cuenta acuse automático. Para seguimiento recurrente se finaliza/sustituye el objetivo anterior y crea revisión consecutiva, anclada al plazo anterior según política aprobada; no se reutiliza el ciclo reservado para P2. Cierre/rechazo cancela objetivos ya no exigibles, conservando incumplimientos; la API valida coherencia entre tipo de objetivo/política. Vencimiento actual: activo y no cumplido y due_at < instante de consulta; al escanear persistir breached_at desde due_at (y hora real de detección en sla_events); cumplimiento tardío conserva incumplimiento. No usar now() en predicado de índice parcial. La vista complaint_queue no incluye PII y permite filtros/consulta; filtrar autorización antes de agregación/paginación. Evitar dashboard que contabilice dos veces un caso por tener dos objetivos vencidos.

## 7. Identidad y privacidad

OIDC issuer+subject, nunca email como identidad. La sesión opaca se almacena como hash de token de alta entropía, no el token. MFA, idle/expiración y authz_version deben verificarse en cada solicitud. Cambios en roles, ámbitos o grants incrementan authz_version de usuarios afectados y revocan sesiones; el almacenamiento de permisos no implica que se hayan asignado capacidades. El seed solo crea catálogos; los permisos y su matriz se aprovisionan tras revisión institucional. Usar separación de pools/roles para operaciones de administración y auditoría.

OTP: desafío HMAC de código+id con secreto fuera de BD, 10 min/5 intentos como referencia; verificación e incremento de intentos atómicos, consumo único y revocación de desafíos anteriores. El registro usa sesión vinculada a email verificado; al finalizar se vincula contacto y se genera tracking; la sesión de seguimiento tiene un único caso. No mostrar si existe contacto/caso; rate limit agregado por destino, caso e IP en gateway/API. Sesiones externas no son prueba de identidad del paciente. Antes de revelar información clínica o de terceros, validar representación y scopes JSON (lista de capacidades tipadas, no campos arbitrarios controlados por usuario). La API restringe DTO, mensajes y adjuntos. En representación, evidencia vinculable vía attachment.representation_grant_id. Las reglas de identidad legal propias de cada caso están pendientes.

Cifrar `*_cipher` en aplicación mediante AEAD y claves gestionadas, incluyendo identificador de versión de clave, nonce y tag. `email_lookup`: HMAC de email normalizado con clave distinta; no hash simple de email. Nombre de reclamante, descripción original y cuerpos de mensajes son text protegido por acceso y cifrado en reposo; si el análisis de amenazas requiere cifrado por campo, migrar a bytea/cifrado en aplicación con evaluación del impacto en búsqueda. No replicar contenido en auditoría/outbox/logs. Búsqueda exacta por número y contacto autorizado; no índices full-text de datos clínicos. Rotación de claves y blind indexes, retención, backup, exportación y residencia por política institucional. El privilegio DB no reemplaza ABAC. RLS no activado; se evalúa como defensa adicional con contexto por transacción y pruebas de pooling.

Adjuntos: objetos privados con clave aleatoria; cuarentena, tipo real y tamaño, antivirus y hash; solo LIMPIO descargable después de autorización por caso y visibilidad/permiso explícito. Durante registro se vincula a sesión de carga; el alta valida propiedad, adjunta y retira vínculo temporal. No se guarda binario clínico en PostgreSQL. Rechazar SVG/ejecutables, evitar previsualización de archivos activos. La tabla no valida almacenamiento remoto ni antivirus por sí misma. El worker purga cargas huérfanas según plazo aprobado; los metadatos asociados a sesiones requieren estrategia de expiración/retención compatible con FK RESTRICT.

Auditoría: actor interno, externo pseudónimo o sistema; outcome, acción, entidad, correlación, fecha, metadatos allowlist (sin cuerpo ni secretos). Registrar lecturas sensibles y descargas, cambios de rol, denegaciones, operaciones administrativas y exportaciones. Triggers bloquean UPDATE/DELETE de históricos en runtime; grants excluyen TRUNCATE. No es inmutabilidad frente a propietario/superusuario. Archivado/purga excepcional y verificable bajo procedimiento DBA y política legal. No exportar por defecto PII; exportaciones P1 auditadas, autorización por objeto y minimización.

## 8. Outbox y jobs

En una transacción, persistir cambios y outbox con dedupe_key única. Dispatcher crea jobs idempotentes y marca dispatched_at en una transacción corta. Worker toma jobs con SKIP LOCKED, token de lease y expiración; commit antes de red/antivirus, reintentos con backoff y máximo, reaper para leases vencidos, actualizar resultado solo si token coincide. Evitar doble ejecución no implica exactly-once de email. `notification_attempts` refleja eventos del proveedor, no lectura por humano; `alerts` mantiene ack humano aparte. OTP en `secret_cipher` temporal cifrado con vencimiento, purga al consumir/enviar/expirar. Los payloads JSON contienen IDs y tipo de evento, no PII. `last_error_code` sanitizado. Las alertas críticas deben encolarse desde alta y tener seguimiento/ack; si falla aviso, canal alternativo acordado. Monitorear edad de outbox, jobs en error y SLA pendientes. Los roles sugeridos son plantilla, no configuración productiva.

## 9. Índices y rendimiento

PK/UNIQUE y FK indexadas según prefijos existentes. Índices de bandeja `(site_id,status,received_at,id)`, `(status,received_at,id)`, por categoría/prioridad vigente, área/usuario y SLA. Paginación keyset `(received_at,id)`; ordenar y filtrar bajo autorización. Índices parciales únicos: clasificación y asignación vigentes, marcador de riesgo vigente, política activa, objetivo activo por caso/tipo/ciclo. Parciales de lectura: objetivos pendientes por due_at, jobs disponibles, leases vencidos, outbox pendiente, alertas sin ack, decisiones por objeto/ámbito/fecha. Medir EXPLAIN (ANALYZE, BUFFERS) con datos sintéticos representativos antes de agregar/eliminar índices. No particionar prematuramente. Auditoría crece: evaluar particionado por fecha, política de retención y exportación a storage con controles de acceso. `prisma db push` no es fuente de verdad de índices/funciones/triggers; conservar migración SQL.

## 10. Migraciones

Baseline inicial SQL en repositorio, un único historial de Prisma Migrate. Para Prisma 7, inicializar un package con versiones compatibles **fijadas** de `prisma`, `@prisma/client`, `@prisma/adapter-pg`, `pg`, `dotenv`, TypeScript. No se ha verificado una versión de parche concreta; revisar compatibilidad con Node LTS, PostgreSQL y estrategia organizacional. El cliente se genera en `generated/prisma` y en Prisma 7 necesita adaptador PostgreSQL al instanciarlo. No copiar secretos al ZIP ni repositorio. Configurar `DATABASE_URL` para CLI (migrator; conexión directa, no pool transaccional para DDL) y otra credencial para API/worker.

En BD nueva y desechable: `pnpm exec prisma validate`; `pnpm exec prisma migrate deploy`; `pnpm exec prisma generate`; `psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f tests/smoke.sql`. Después aplicar seed idempotente en ambiente apropiado. Verificar migraciones e introspección comparando constraints/triggers/vistas por catálogos `pg_catalog`. No aplicar esta migración sobre una BD que ya tenga tablas: reconciliar esquema y efectuar baseline probado (`migrate resolve --applied` solo si corresponde realmente). No ejecutar SQL manualmente y luego migrate deploy sobre misma BD sin reconciliar historial.

Desarrollo: editar schema; `pnpm exec prisma migrate dev --create-only --name nombre`; revisar diff y agregar SQL para CHECK, triggers, índices parciales y vistas; ejecutar `migrate dev` en BD local; ejecutar tests y repetir en BD desde cero. No modificar migraciones ya aplicadas. Prisma puede omitir o interpretar características según versión; revisar cada migración para evitar pérdida de objetos personalizados. Referencia Prisma 7: https://www.prisma.io/docs/orm/v7/prisma-migrate/workflows/unsupported-database-features .

Staging/producción: respaldo verificado, migrator separado, gate CI/CD y `migrate deploy` como job único; revisar locks, statement_timeout y lock_timeout conforme al cambio, mantener historial. Cambios incompatibles mediante expand–migrate–contract (agregar nullable, desplegar compatibilidad, backfill por lotes, validar, endurecer, retirar al final). Para índices grandes CREATE INDEX CONCURRENTLY fuera de transacción, migración separada. Nuevos valores enum: agregar primero y usar después en otra transacción. Reversión preferente roll-forward, migraciones compatibles con aplicación anterior; recuperar backup/PITR solo por procedimiento de incidente y con aceptación de pérdida potencial. Prohibido `migrate reset` y `db push` en producción.

Orden de evolución: (1) baseline P0, (2) seed/provisión institucional, (3) UI y operaciones P0, (4) P1 solicitudes/reporting, (5) P2 reapertura y encuesta con nuevo ciclo de resolución. La baseline incluye las tablas P1 para evitar migración innecesaria inicial, no habilita esas funciones por sí misma. No iniciar producción sin ejecutar pruebas reales, revisión de privilegios y pruebas negativas de ABAC, recuperación, seguridad de adjuntos, alertas críticas, OTP, aprobación, concurrencia y migraciones.

## 11. Limitaciones y decisiones pendientes

- Se asumen áreas/servicios por sede y no transferencias intersede en v1; validar organización real.
- Política de aprobación conservadora, sin autoaprobación y por especialidad, aún no aprobada por clínica.
- Calendario, feriados, corte, seguimiento crítico, horarios y límites de almacenamiento/retención no fueron provistos. No hay datos reales ni credenciales.
- Sin políticas RLS activas ni roles/login productivos ni matriz de permisos asignada; backend ABAC imprescindible. Revisar grants por columna, controles de schema/public y ACL por entorno.
- No hay implementación de servicios, endpoints, cifrado, autorización, antivirus, auditoría automática ni worker; las tablas y restricciones proveen base, no sustituyen lógica de aplicación. No se certifica cumplimiento legal.
- Validación estática únicamente: no hay servidor PostgreSQL ni CLI Prisma disponible en entorno actual. Los archivos no han sido migrados, compilados ni probados contra motor. Ver `VALIDACION.md`.

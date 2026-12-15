# API REST del MVP — contrato técnico v1.0

Estado: borrador implementable, no API en ejecución. Base: `especificacion_funcional_mvp_v1.md`, `arquitectura_tecnica_mvp_v1.md` y `modelo_datos_mvp/README.md`, `prisma/schema.prisma` y migración SQL inicial. Se inspeccionaron las fuentes locales. Se mantienen institución única, múltiples sedes, áreas por sede, sin transferencias intersede ni reapertura/encuestas P2.

## 1. Uso del paquete

- `openapi.yaml`: OpenAPI 3.1.0 autocontenido, 100 operaciones, 75 rutas y 137 esquemas, ejemplos sintéticos. 59 P0 y 41 P1. Las extensiones `x-priority`, `x-permission`, `x-abac`, `x-concurrency` y `x-idempotency` describen requisitos del servidor, no controles ejecutables por Swagger.
- `endpoints.md`: inventario por módulo, request, response, estado HTTP y capacidad.
- `operation-permissions.json`: inventario para preparar catálogo de permisos y tests; no asigna capacidades a usuarios.
- `VALIDACION.md`: verificaciones estáticas y limitaciones.

Copiar a `docs/api/`. Mantener contrato como fuente de verdad; generar tipos/cliente en `packages/api-client`, DTOs/validadores y pruebas en `packages/contracts`; controladores de `apps/api` llaman casos de uso de `packages/backend`. Configurar el gateway para exponer `/api/v1/public` únicamente en host externo y `/api/v1/internal` únicamente en host interno; API no accesible por otros caminos. No exponer contrato interno ni Swagger al público; generar una versión pública filtrada para integradores si fuese necesario. Servidor relativo `/api/v1`, no se inventa hostname real.

## 2. Convenciones y DTOs

JSON camelCase; UUID internos, número público base32 de 16 caracteres; fechas UTC RFC 3339, fechas civiles YYYY-MM-DD. No usar número público como secreto. Request DTOs cerrados (reject unknown), validar tipos/formatos/tamaño, IDs activos y pertenecientes al ámbito, JSON sin coerción peligrosa; límites reales del gateway también aplican. String de texto plano, escapar al presentar; no HTML libre. Las fechas de vencimiento las determina el servidor, excepto fecha de derivación propuesta que debe comprobarse con SLA. Prohibido mass assignment y exponer objetos Prisma. En respuesta campos restringidos se omiten mediante allowlist y no se rellenan con datos de otra persona. Campos opcionales ausentes y null explícito tienen semántica distinta. Los límites concretos en contrato son propuestas; PDF/JPEG/PNG, 10 MiB por archivo, 5 por caso total, cuota global y escaneo. Los números de tamaño son seguros porque son acotados. Aceptación de aviso versionado no constituye validación legal de base jurídica.

`ComplaintSummary` usa proyecciones reducidas de clasificación y asignación (sin texto de motivos ni PII). `ComplaintDetail` agrega secciones según autorización; historias se consultan paginadas. `PublicComplaint` es proyección independiente sin versión interna, notas, riesgos ni autor/especialidades. El texto institucional también necesita revisión de divulgación, no alcanza con filtrar claves JSON. Los campos del evento/reclamante/paciente pueden quedar omitidos para roles con autorización limitada. No exportar PII por defecto.

## 3. Identidad y seguridad

Interna: BFF OIDC Authorization Code + PKCE, state/nonce, callback fijo, validar firma/issuer/audience/expiry y MFA exigido por IdP. Solo usuario aprovisionado por issuer+subject, no por email. Cookie __Host-internal; Secure, HttpOnly, SameSite=Lax, Path=/ sin Domain. Session id opaco CSPRNG, hash en DB; no exponer tokens IdP al frontend. GET /internal/auth/session devuelve capacidades, ámbitos y token CSRF; logout revoca sesión. Tiempo de inactividad inicial 15–30 min, máximo 8 h, política pendiente. Cambios de acceso incrementan authzVersion y revocan sesiones; verificar en cada solicitud, step-up cuando proceda.

Externa: registration-challenges y tracking-challenges separados; resultado 202 indistinguible con challengeId señuelo si no es elegible (no crear fila SEGUIMIENTO sin caso por CHECK). OTP 6 dígitos CSPRNG, HMAC secreto + challengeId, 10 min, 5 intentos, cooldown 60s, invalidación de previos, límites por destino/caso/IP. Fallo genérico, no revelar existencia, tiempos equivalentes. Comparación segura y consumo atómico. Registro entrega cookie __Host-registration; verificar email coincide con sesión, admitir un alta por sesión y permitir solo replay exacto tras alta. Seguimiento entrega __Host-tracking ligado a un caso; solicitar OTP de seguimiento aparte. Ambas sesiones externas: propuesta 15 min idle, máximo 30 min. OTP prueba control del buzón, no identidad del paciente. Acreditación de representación PENDIENTE al alta por tercero, revisión explícita por persona autorizada; scopes tipados propuestos DATOS_PACIENTE, RESPUESTA_CLINICA, ADJUNTOS_CLINICOS y fecha de expiración. Revocación se verifica en todas las lecturas y descargas; no basta la cookie. La recuperación o excepción de contacto requiere canal institucional no definido.

CSRF: comandos autenticados requieren X-CSRF-Token ligado a sesión y Origin allowlist; desafíos/verify sin sesión validan Origin y Content-Type para reducir login CSRF. Callback usa state; no redirecciones arbitrarias. CORS deshabilitado salvo configuración explícita. Cache-Control no-store en respuestas, HSTS/CSP/nosniff. Rate limits distribuidos; no almacenar datos clínicos en logs, eventos, URLs o terceros. X-Correlation-Id generado por servidor. Auditar lectura sensible antes de devolver datos; fallo auditoría implica no entregar. Nunca enviar detalles clínicos por email.

## 4. Autorización

Guard de autenticación → guard de capacidad → política de objeto (actor, acción, caso, sede, área, sensibilidad, representación, estado, grants) → validar DTO y precondiciones en caso de uso → proyección de salida. Consultas aplican filtros de autorización antes de count/cursor. Si falta rol/capacidad y la operación no revela objeto: 403; recurso fuera de ámbito o inexistente: 404 uniforme. Permisos no se deducen del rol de frontend. Grants y alcance deben revalidarse dentro de transacciones sensibles; no permitir escalamiento de privilegios vía admin. El rol AUDITOR no escribe en dominio; su lectura genera auditoría del sistema. ADMIN no obtiene acceso a reclamos por defecto. Los permisos de x-permission son nombres propuestos, no existen aprovisionados en el seed previo.

| Capacidad | Operador | Área | Supervisor/calidad | Admin | Auditor |
|---|---|---|---|---|---|
| complaints.read | Casos asignados/cola autorizada | Área asignada | Ámbito habilitado | No | Lectura concedida |
| complaints.review, classification.write, assignments.write | Sí en ámbito | No | Sí | No | No |
| assignments.accept/reject/return, reports.write | Según capacidad | Asignación vigente | Según capacidad | No | No |
| notes.write, messages.notice, information.write, responses.write/publish | Sí con precondiciones | Informe/nota si concedido; no publicar | Sí con precondiciones | No | No |
| approvals.decide | No por defecto | Solo grant especializado explícito | Grant especializado | No por defecto | No |
| closures.propose/execute, complaints.reject | Casos simples | No | Críticos y casos autorizados | No | No |
| risk.clear, representation.decide, attachments.grant | Solo competencia explícita | Solo competencia explícita | Competencia y ámbito | No automático | No |
| admin.* | No | No | Si delegado | Sí con alcance de delegación | Configuración lectura explícita |
| reporting/audit/exports.* | Según concesión | Según concesión | Según concesión | No implícito | Solo lectura y exportación concedidas |

Aprobación propuesta: sensible/crítico o cualquier marcador requiere CALIDAD; LEGAL para legal/mala praxis; CLINICA para riesgo actual/seguridad/evento adverso/mala praxis; PRIVACIDAD para privacidad; RRHH para discriminación/acoso. La última decisión de cada ámbito aplicable debe ser APROBADA, vinculada a versión/propuesta y reviewRevision vigente; grant activo, autor distinto; revalidar al publicar/cerrar. Propuesta de cierre independiente. Si no existe revisor autorizado, bloquear y escalar. No aprobar por ser supervisor genérico. No publicar avisos para evadir aprobación; en casos sensibles, avisos genéricos sin contenido del caso.

## 5. Comandos y flujo

```mermaid
sequenceDiagram
 participant U as Portal
 participant A as API
 participant D as PostgreSQL
 participant W as Worker
 U->>A: POST registration-challenges
 A-->>U: 202 challengeId genérico
 W-->>U: OTP por email
 U->>A: POST registration-challenges/verify
 A-->>U: Cookie registro + CSRF
 U->>A: POST uploads (opcional)
 A-->>U: 202 id, CUARENTENA
 U->>A: POST complaints + Idempotency-Key
 A->>D: Alta + clasificación + SLA + auditoría + outbox
 D-->>A: Commit
 A-->>U: 201 number
 W->>D: Despachar alertas y escanear
```

```mermaid
stateDiagram-v2
 [*] --> NUEVO
 NUEVO --> EN_REVISION: review
 EN_REVISION --> DERIVADO: assignments
 DERIVADO --> EN_GESTION: accept
 DERIVADO --> EN_REVISION: reject assignment
 EN_GESTION --> EN_REVISION: return / reasignar
 EN_REVISION --> PENDIENTE_INFORMACION: P1 request
 EN_GESTION --> PENDIENTE_INFORMACION: P1 request
 PENDIENTE_INFORMACION --> EN_REVISION: resume_status
 PENDIENTE_INFORMACION --> EN_GESTION: resume_status
 EN_GESTION --> RESPONDIDO: publish
 RESPONDIDO --> CERRADO: close
 EN_REVISION --> RECHAZADO: reject complaint
```

Estado vencido es derivado de SLA, no enum. P1 cierre por falta de respuesta solo con política aprobada, propuesta SIN_RESPUESTA, razón y revisión obligatoria (SQL lo contempla); no cierre automático. Para reasignación desde DERIVADO/EN_GESTION, respetar las dos transiciones SQL (EN_REVISION, DERIVADO) en una transacción, versión avanza dos veces, auditoría de ambas. Informe de área no publica automáticamente. Cierre manual congela resolución y finaliza asignación/objetivos; no reabrir en MVP. P0 alerta crítica se persiste y encola en alta; acuse humano distinto de entrega de email. Aviso de urgencia no reemplaza guardia.

## 6. Errores y paginación

Errores Problem Details con type URI estable, title, status, code, correlationId y detail/errors opcionales sanitizados. Nunca stack, consultas, OTP, DNI o descripciones de pacientes. Códigos propuestos: VALIDATION_ERROR (400), AUTH_REQUIRED / OTP_INVALID (401), FORBIDDEN / CSRF_INVALID (403), RESOURCE_NOT_FOUND (404), VERSION_CONFLICT / INVALID_TRANSITION / IDEMPOTENCY_CONFLICT / REQUEST_IN_PROGRESS (409), PRECONDITION_FAILED (412), PAYLOAD_TOO_LARGE (413), UNSUPPORTED_MEDIA_TYPE (415), BUSINESS_RULE_VIOLATION / APPROVAL_REQUIRED / ATTACHMENT_NOT_CLEAN (422), PRECONDITION_REQUIRED (428), RATE_LIMITED (429), INTERNAL_ERROR (500), SERVICE_UNAVAILABLE (503). Retry-After segundos para 429/503. Reintentar 503/429 con backoff y clave original; no reintentar 409 de versión automáticamente. Si 401, autenticar y reconciliar antes de emitir nuevo comando. Los ejemplos se incluyen en YAML.

Paginación cursor opaco firmado o autenticado (no mera base64), limit 25 por defecto, máximo 100; bandeja orden `(received_at DESC,id DESC)`, históricos `(created_at DESC,id DESC)`; catálogos `(id ASC)` o clave estable documentada por operación. Cursor ligado a actor/ámbito, filtros y orden; validar expiración e invalidación al cambiar permisos. No usar total por defecto. Consultar limit+1, nextCursor null si termina. Filtrar RBAC+ABAC antes de paginar; no snapshots consistentes entre páginas, filas cambiantes pueden desaparecer; la exportación tiene snapshot/control separado. `from` inclusivo, `to` exclusivo sobre fecha de recepción en bandeja/dashboard/export, sobre createdAt en auditoría. `mine=true` filtra asignación vigente a actor. `overdue` según objetivos activos, no estado. Dashboard cuenta casos distintos, no objetivos; abiertos excluye CERRADO/RECHAZADO, críticos = prioridad CRITICA vigente entre abiertos; agrupaciones misma población filtrada; `new` = NUEVO. Búsqueda por número exacto; búsqueda por DNI/email de operador no se habilita en v1 hasta definir blind indexes, autorización y política (diferencia con alcance funcional de búsqueda autorizada).

## 7. Idempotencia y concurrencia

Los POST de creación y comandos de dominio, y cambios de configuración, usan Idempotency-Key aleatoria (16–128 chars). No se exige a desafío OTP (generar nuevos bajo cooldown, consumir una sola vez), logout (revocación) ni callback. Scope derivado de actor/sesión, operación y ruta concreta; requestHash de cuerpo canónico + parámetros relevantes + versión esperada (multipart: hash de bytes y metadatos canónicos, no boundary). Misma clave y mismo hash: no repetir efecto; conservar código y resultado mínimo, reautorizar antes de replay; diferente hash: 409. Reserva/transacción única para DB; operaciones de storage usan staging temporal y reconciliación de huérfanos. Concurrente en curso: 409 REQUEST_IN_PROGRESS o esperar de forma acotada. TTL 24 h como propuesta (no reutilizar clave al expirar, reconciliar); registro consume sesión de alta y permite solo replay dentro de sesión/ventana autorizada, no después de perder autorización. Nunca guardar cuerpo sensible completo. Admin replay reevalúa permiso; si representación cambia, devolver resultado reconstruido autorizado o error uniforme. La expiración de sesión no extiende idempotencia automáticamente. Replay reconocido antes de validar versión actual, después de autenticación y autorización.

Para escrituras internas del agregado, `X-Expected-Version` entero leído del detalle. Bajo transacción, SELECT FOR UPDATE, comparar, aplicar ABAC y estado, insertar hijos, actualizar version por cada UPDATE (trigger SQL), review_revision solo cuando cambia materialidad, auditoría/outbox e idempotencia en commit. Conflicto 409 VERSION_CONFLICT. El cliente refresca y pide confirmación antes de intentar un comando distinto con nueva clave. Recursos hijos se resuelven a su reclamo antes de bloquear, sin exponer existencia. Worker también respeta lock y actualiza versiones cuando altera estado/materialidad; OTP y comandos externos P1 serializan caso y solicitud en servidor, sin exponer versión interna. Para catálogos/accesos PATCH/PUT se propone If-Match con ETag fuerte de representación/versionado efectivo, 412 si obsoleto y 428 si falta; bloquear fila/clave natural y recomputar bajo lock, sin mezclar semántica de If-Match con 409 del agregado. Los triggers previos no garantizan todos los efectos en hijos: implementación debe hacer cumplir este protocolo.

## 8. Adjuntos, SLA, alertas y exportaciones

Multipart streaming con cuota, validación de firma y tamaño, nombres saneados, cuarentena privada, hash, scanner aislado. POST 202 indica recepción no análisis satisfactorio. GET status sin acceder a bytes. Solo LIMPIO y autorización permiten descargar; representación RESTRINGIDA; descargas por API autenticadas y auditadas antes de transmitir con Content-Disposition: attachment y nosniff. No URL S3 pública. Cargas abandonadas se purgan según política; nunca borrar evidencia asociada por accidente. P1 permite cargar evidencia de solicitud abierta con vínculo a la sesión y requestId; al responder, vincular a mensaje del usuario de forma atómica. No confiar en tipo/visibilidad aportados por usuario.

SLA primera respuesta y resolución desde recepción, no resetear por cambios de prioridad. Primera respuesta humana sustantiva autorizada o respuesta institucional, no confirmación automática. Calendario versionado, historial de breaches, no pausa automática por solicitud. Propuesta crítica alerta inmediata, 4 horas corridas de objetivo, seguimiento diario; cobertura humana y fallback a validar. Worker no expone endpoints de ejecución pública. Outbox/jobs/notification_attempts son internos.

Exportación CSV P1 asíncrona de universo autorizado, sin PII por defecto, revisar alcance al ejecutar y descargar, usuario solicitante, expiración, escape de celdas con fórmula y auditoría. No PDF/Excel avanzado. Ruta devuelve id de exportación y estado, descarga solo al completar. Si permiso cambia, denegar/invalidar. Política de retención del archivo pendiente.

## 9. Gaps de persistencia y decisiones de diseño (no aplicados)

1. **P0 idempotencia general:** tabla idempotency_keys original solo complaintId y responseCode. Agregar referencia de resultado (`result_type`, `result_id`, `result_version` nullable según operación, además de `completed_at`), estado de reserva si se necesita coordinar storage, y metadatos mínimos allowlist para reconstruir recibos; no almacenar DTO sensible. Asociar ámbito a ruta concreta mediante operation canonical o hash. Agregar mecanismo durable de sesión de alta consumida (ej. `registration_receipts` con sessionId UNIQUE y complaintId, permite replay de clave original). El esquema actual no fuerza una sola alta por sesión. Hacer migración revisada + Prisma + tests, no se modifica baseline silenciosamente.
2. **P1 exportación:** no existe tabla export_requests. Propuesta: id UUID, requesterId FK users, filtros normalizados no PII, scope hash/authzVersion, jobId FK jobs UNIQUE, privateStorageKey nullable, createdAt, completedAt, expiresAt; estado desde jobs. Incluir límites, limpieza y permisos. No usar job.payload como almacén de archivo.
3. **P1 adjuntos a solicitudes:** attachments carece de FK a information_requests/public_messages. Incorporar `information_request_id` nullable y `public_message_id` nullable, FK compuestas por complaintId, propiedad temporal por uploadSessionId, validar request/message del mismo caso. Crear asociación segura en respuesta; garantizar una solicitud operativa abierta por caso mediante índice parcial si se adopta esa política. El modelo base tiene ambas tablas pero no este vínculo.
4. **Administración:** roles base se preconfiguran; APIs permiten asignaciones, no creación de roles/permissions arbitrarios; código inmutable, desactivar catálogo sin borrar, no mover área/servicio entre sedes. Aprovisionamiento P0 por scripts y revisión institucional, pantallas/API admin P1. Si se requiere creación de roles en UI, ampliar contrato. ETag de configuración puede implementarse sin columna adicional (hash de proyección canónica bajo lock), evaluar revision DB en futuro.
5. **Privacidad y publicación:** validación por especialidad, scopes, límites, P0 vs P1, ETag admin y CSV son decisiones propuestas. Proyección externa inicial deliberadamente acotada, sin texto original ni datos de paciente por defecto. Ampliar solo tras política de representación. P1 solicitudes pueden habilitarse separadamente. No se incluyó búsqueda por texto/DNI ni reapertura, cuentas externas permanentes, multitenancy, IA, integrations o encuesta. Los endpoints son contratos, no implementación.

## 10. NestJS y gate de implementación

Guards de sesión, capability, CSRF; `ValidationPipe`/validador JSON Schema con whitelist + forbidNonWhitelisted, no coerción implícita; filtro global Problem Details; interceptor correlation/no-store, casos de uso con transaction boundary y acceso por políticas. OpenAPI como contrato controlado: verificar deriva entre controllers y YAML, generar cliente tipado, no confiar en validación cliente. Para importar usar editor Swagger local/protegido (no subir datos reales). En CI instalar validador OpenAPI 3.1 y generator compatibles fijando versiones, lint y validar YAML, generar tipos, compilar, probar PostgreSQL real con migración baseline y las extensiones, Testcontainers/Playwright, pruebas negativas por operación y rol/ámbito. Ejemplos sintéticos en YAML.

Casos mínimos de prueba: alta idempotente misma clave, distinta carga 409, concurrente, replay posterior a versión modificada, segundo alta con clave distinta, OTP señuelo/no enumeración, límite e intento agotado, acceso a otro caso, familiar sin autorización, grant vencido, descarga en cuarentena/error, derivación a otra sede, dos operadores clasificando, respuesta editada tras aprobación, autor autoaprobando, reviewer revocado, cierre sin propuesta, alertas sin acuse, falla email/outbox, filtro antes de cursor/count, cambio permisos invalida cursor, exportación sin permiso o caducada, CSRF, mass assignment, errores sanitizados, auditoría fallida, configuración ETag obsoleto. No operar con datos reales sin pruebas y revisión de seguridad/legal.

Referencias técnicas: OpenAPI 3.1 https://spec.openapis.org/oas/v3.1.0.html ; HTTP Semantics https://www.rfc-editor.org/rfc/rfc9110.html ; Problem Details https://www.rfc-editor.org/rfc/rfc9457.html . No se afirma que el contrato sea una certificación ni una versión implementada.

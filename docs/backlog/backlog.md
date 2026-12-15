# Backlog técnico — Nexo Salud MVP v1.0

Cada historia tiene criterios de aceptación y subtareas estimadas. P0 = núcleo seguro; P1 = primera versión ampliada; P2 fuera de alcance. Las jornadas se estiman exclusivamente en subtareas; 1 jornada = 8 h.

## S01 — Fundaciones
Monorepo, baseline validado y contratos

### F01 · Acordar políticas y criterios de salida (P0)
Equipo de producto y clínica: registrar y validar decisiones institucionales; aprobación externa requerida para producción.

**Épica:** Fundaciones y contratos | **Dependencias:** ninguna | **Fuentes:** Arquitectura §15; funcional §6,9,13

**Aceptación:** Cada política tiene responsable, estado y fecha de revisión; sin aprobación institucional de políticas críticas no se autoriza producción; no prometer atención 24/7.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| F01-OPS | OPS | 3 | Preparar ADR y matriz de responsables: base jurídica, retención, representación, SLA, cobertura crítica, aprobaciones, hosting y SLO. |
| F01-QA | QA | 1 | Definir casos de aceptación y evidencias requeridas para cada decisión. |

**Operaciones API:** Transversal / sin endpoint propio

### F02 · Monorepo y pipeline base (P0)
Equipo de desarrollo: compilar y probar cuatro aplicaciones con paquetes compartidos.

**Épica:** Fundaciones y contratos | **Dependencias:** ninguna | **Fuentes:** Arquitectura §4,12 ADR-001/002/010

**Aceptación:** Pipeline reproducible desde checkout limpio; ambientes aislados; .env.example sin credenciales; las cuatro aplicaciones compilan y arrancan con datos sintéticos.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| F02-OPS | OPS | 4 | Configurar pnpm/Turbo, Docker Compose local, CI con lint, tipos, tests, escaneo de secretos y dependencias. |
| F02-BE | BE | 2 | Inicializar NestJS API/worker y paquetes backend/database/contracts con healthchecks. |
| F02-FE | FE | 2 | Inicializar React/Vite portal y backoffice, paquetes ui y api-client, routing y build. |

**Operaciones API:** Transversal / sin endpoint propio

### F03 · Validar baseline PostgreSQL y Prisma (P0)
Equipo técnico: disponer de esquema reproducible y controles de BD verificados.

**Épica:** Fundaciones y contratos | **Dependencias:** F02 | **Fuentes:** Modelo §2–11; arquitectura ADR-004

**Aceptación:** Baseline se instala en BD vacía; Prisma y SQL coinciden; usuario runtime no puede hacer DDL ni alterar auditoría; pruebas con PostgreSQL real verdes.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| F03-BE | BE | 4 | Ejecutar Prisma validate/generate, migrate deploy y smoke SQL del ZIP; reparar drift o SQL inválido con cambios revisados. |
| F03-OPS | OPS | 2 | Crear roles migrator/API/worker/audit, conexión TLS y Testcontainers/CI con PostgreSQL. |
| F03-QA | QA | 2 | Probar FK compuestas, triggers, índices únicos parciales y protección de históricos. |

**Operaciones API:** Transversal / sin endpoint propio

### F04 · Contrato OpenAPI y capa HTTP común (P0)
Integrador: usar un cliente tipado y errores predecibles.

**Épica:** Fundaciones y contratos | **Dependencias:** F02 | **Fuentes:** API §1,2,6,10; RB-19

**Aceptación:** Validador y generación cliente pasan CI; no se aceptan campos desconocidos; contrato y rutas tienen control de deriva.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| F04-BE | BE | 3 | Validar OpenAPI 3.1 completo; configurar DTO strict, Problem Details, correlación, no-store, rate limit y límites HTTP. |
| F04-FE | FE | 2 | Generar cliente TypeScript y capa TanStack Query con cookies, CSRF, errores y cancelación. |
| F04-QA | QA | 1 | Verificar ejemplos, tipos y fallas 400/401/403/404/429/503 sin PII. |

**Operaciones API:** Transversal / sin endpoint propio

### F05 · Sistema de diseño y layouts (P0)
Usuario: navegar con controles consistentes y accesibles.

**Épica:** Fundaciones y contratos | **Dependencias:** F02 | **Fuentes:** UX §3–7; EXT-01, INT-01

**Aceptación:** Componentes documentados y reutilizables; pruebas axe sin violaciones críticas en componentes probados; portal y backoffice tienen rutas separadas.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| F05-FE | FE | 4 | Implementar tokens, primitives, layouts responsive, stepper, DataTable, timeline, estados vacíos/error/foco. |
| F05-QA | QA | 2 | Revisar contraste, teclado, reflow, etiquetas, avisos y tamaño de objetivos en componentes. |

**Operaciones API:** Transversal / sin endpoint propio

### F06 · Semillas y catálogos de arranque (P0)
Administrador: iniciar P0 sin UI administrativa con configuración trazable.

**Épica:** Fundaciones y contratos | **Dependencias:** F03 | **Fuentes:** INT-12; RB-11; arquitectura ADR-004; API §9

**Aceptación:** Repetir seed no duplica catálogos; datos productivos se aprovisionan mediante procedimiento autorizado sin usuarios de prueba ni acceso implícito a reclamos.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| F06-BE | BE | 3 | Crear seed idempotente de 14 categorías, sedes, servicios, áreas, roles/capacidades, calendarios/políticas y usuarios sintéticos. |
| F06-QA | QA | 1 | Comprobar referencialidad, segunda ejecución y acceso inicial mínimo. |

**Operaciones API:** Transversal / sin endpoint propio

### F07 · Extensión P0 de idempotencia y sesión consumida (P0)
Operador y reclamante: reintentar sin duplicar resultados.

**Épica:** Fundaciones y contratos | **Dependencias:** F03 | **Fuentes:** RB-01,19,20; API §7,9 gaps 1

**Aceptación:** Migración nueva sin reescribir baseline; replay misma clave retorna resultado autorizado; distinta carga 409; segunda alta con otra clave no genera segundo caso.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| F07-BE | BE | 4 | Agregar migración de idempotency_keys general, result_type/id/version y registro único de sesión consumida; actualizar Prisma y crear repositorio transaccional. |
| F07-QA | QA | 2 | Probar unicidad de sesión, colisión de hash, replay, rollback y concurrencia con PostgreSQL. |

**Operaciones API:** Transversal / sin endpoint propio

## S02 — Identidad y servicios base
Sesiones, políticas, auditoría y outbox

### A04 · Outbox, jobs y notificaciones (P0)
Equipo operativo: recibir avisos persistentes sin perder un reclamo ante caída de email.

**Épica:** Identidad, permisos y auditoría | **Dependencias:** F03, F04 | **Fuentes:** RB-05,06; ADR-005; API §8

**Aceptación:** Commit no depende de proveedor; reintentos acotados e idempotentes; fallo visible y recuperable; email sin datos clínicos.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| A04-BE | BE | 4 | Implementar claim de jobs con lease/reintentos/dedupe, outbox transaccional, proveedor email y notification_attempts sin PII clínica. |
| A04-OPS | OPS | 2 | Configurar sandbox email, monitoreo backlog y dead-letter/runbook. |
| A04-QA | QA | 2 | Simular caída, expiración de lease, duplicación y recuperación. |

**Operaciones API:** Transversal / sin endpoint propio

### A01 · Acceso institucional OIDC y MFA (P0)
Personal interno: iniciar/cerrar sesión segura y verificar estado de sesión.

**Épica:** Identidad, permisos y auditoría | **Dependencias:** F04, F06 | **Fuentes:** INT-01; ADR-003; API §3

**Aceptación:** Sin MFA válido no hay sesión interna; cookies __Host seguras; sesión expirada no autoriza; logout revoca y limpia datos.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| A01-BE | BE | 5 | Implementar BFF OIDC state/nonce/PKCE, validación de issuer/audience y evidencia MFA, sesiones opacas revocables y logout. |
| A01-FE | FE | 3 | Login institucional, retorno, expiración, limpieza de caché y estados de error. |
| A01-QA | QA | 2 | Probar state/nonce inválidos, MFA ausente, revocación, cookies y CSRF. |

**Operaciones API:** internalLogin, internalCallback, getInternalSession, internalLogout

### A02 · Motor RBAC + ABAC y proyecciones (P0)
Supervisor: impedir accesos fuera de sede, área, sensibilidad o capacidad.

**Épica:** Identidad, permisos y auditoría | **Dependencias:** A01, F06 | **Fuentes:** RB-08,16,20; INT-01,03; ADR-007

**Aceptación:** Cada consulta filtra antes de paginar; acceso fuera de ámbito 404 uniforme; capacidades sin contexto no autorizan; controles en servidor.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| A02-BE | BE | 5 | Implementar guards/policies de capacidad, site/area scope, reviewer grants y denegación por defecto; DTOs separados; revocación de permisos. |
| A02-FE | FE | 2 | Adaptar menús, acciones y estados 403/404 a capacidades devueltas; no confiar en UI. |
| A02-QA | QA | 3 | Matriz de usuarios cruzados, admin sin acceso, auditor solo lectura y BOLA por URL. |

**Operaciones API:** Transversal / sin endpoint propio

### A03 · Auditoría transaccional y de accesos (P0)
Auditor: obtener evidencia íntegra sin copias innecesarias de datos sensibles.

**Épica:** Identidad, permisos y auditoría | **Dependencias:** F03, A02 | **Fuentes:** RB-03,13; INT-13 (generación P0); ADR-008

**Aceptación:** Comando relevante confirma auditoría en misma transacción; acceso sensible registra evidencia; no se guardan OTP, secretos o texto clínico en logs.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| A03-BE | BE | 4 | Servicio append-only con actor, acción, correlación y allowlist de cambios; registrar accesos, descargas, decisiones y fallo seguro. |
| A03-QA | QA | 2 | Verificar rollback cuando falla auditoría y no alteración por credenciales runtime. |

**Operaciones API:** Transversal / sin endpoint propio

## S03 — Acceso y recepción I
OTP, adjuntos y bandeja sintética

### P01 · Inicio y catálogos públicos (P0)
Paciente: entender el canal y seleccionar sede/servicio/categoría.

**Épica:** Portal externo y seguimiento | **Dependencias:** F05, F06, F04 | **Fuentes:** EXT-01; HU-01; RB-20

**Aceptación:** Acceso sin login; no promete atención de emergencias; catálogos inactivos no se ofrecen.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| P01-BE | BE | 1 | Exponer proyección pública de catálogos activos sin estructura interna sensible. |
| P01-FE | FE | 3 | Inicio, ayuda, privacidad y aviso de urgencia configurable, responsive. |
| P01-QA | QA | 1 | Probar navegación por teclado, catálogo dependiente de sede y aviso visible. |

**Operaciones API:** getPublicCatalogs

### P02 · OTP de registro y seguimiento (P0)
Reclamante: verificar correo con sesión temporal vinculada a alta o caso.

**Épica:** Portal externo y seguimiento | **Dependencias:** A04, A02, F07 | **Fuentes:** EXT-02,04; HU-04; RB-20

**Aceptación:** OTP no revela existencia; sesión registro no da acceso a otro caso; seguimiento solo un caso; TTL y límites configurables.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| P02-BE | BE | 5 | Desafíos OTP HMAC, señuelo anti-enumeración, TTL/intentos/reenvío, sesiones separadas y logout; verificar ámbito en cada operación. |
| P02-FE | FE | 4 | Flujos OTP registro/consulta, reenvío, pegar código, expiración y mensajes genéricos. |
| P02-QA | QA | 3 | Probar código incorrecto/vencido, rate limit, replay, enumeración y cruce de sesión/caso. |

**Operaciones API:** registrationChallenge, registrationVerify, getRegistrationSession, registrationLogout, trackingChallenge, trackingVerify, getTrackingSession, trackingLogout

### A05 · Bandeja, detalle y revisión inicial (P0)
Operador: consultar casos autorizados e iniciar revisión.

**Épica:** Gestión operativa y SLA | **Dependencias:** A02, A03, F07 | **Fuentes:** INT-02,03; HU-08,09; RB-02,03,19

**Aceptación:** Solo casos autorizados; número/estado/prioridad/categoría/área/sede/SLA filtrables; doble review no sobrescribe; DNI/email diferidos conforme API.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| A05-BE | BE | 4 | Implementar GET bandeja/detalle con filtros y cursor vinculado a ámbito, y comando review con versionado, auditoría e idempotencia. |
| A05-FE | FE | 5 | Bandeja, filtros, detalle/timeline y acción iniciar revisión; actualizar estado y manejar conflicto. |
| A05-QA | QA | 2 | Probar aislamiento, cursor inválido, conflicto concurrente, datos omitidos y texto original inalterable. |

**Operaciones API:** listComplaints, getComplaint, reviewComplaint

### P03 · Carga, cuarentena y escaneo de evidencia (P0)
Reclamante: adjuntar archivos sin exponer contenido inseguro.

**Épica:** Evidencia y almacenamiento seguro | **Dependencias:** P02, A04 | **Fuentes:** EXT-02; HU-03; RB-13; ADR-006

**Aceptación:** No se descarga archivo pendiente/rechazado/error; sesión no puede asociar objeto ajeno; escaneo fail-closed; sin enlaces públicos.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| P03-BE | BE | 4 | Implementar uploads públicos por sesión, límites de tamaño/tipo real, objetos privados y estado de escaneo; workers aislados y limpieza huérfanos. |
| P03-FE | FE | 3 | AttachmentPicker con progreso, error, eliminación local, estado de análisis y límites. |
| P03-OPS | OPS | 2 | Configurar storage cuarentena/limpio, antivirus actualizado y credenciales mínimas. |
| P03-QA | QA | 2 | Probar tipo falso, tamaño, archivo malicioso simulado, timeout, acceso cruzado. |

**Operaciones API:** createRegistrationUpload, getRegistrationUpload

## S04 — Recepción II
Alta, seguimiento y clasificación. **v0.4.0: código incorporado; gates de integración y aprobación pendientes.** Ver `estado-sprint4.md`.

### P04 · Alta de reclamo y comprobante (P0)
Paciente/familiar: registrar un caso, obtener número y confirmación.

**Épica:** Portal externo y seguimiento | **Dependencias:** P01, P02, P03, F07, A03 | **Fuentes:** EXT-02,03; HU-01,02; RB-01,02,05,19,20

**Aceptación:** 201 con número único; descripción original protegida; riesgo actual marca CRITICA y genera alerta persistente; mismo envío no duplica; comprobante sin PII. Objetivos iniciales persistidos desde recepción; G06 completa recálculo y alertas periódicas.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| P04-BE | BE | 5 | Validar DTO, relación/consentimiento, número aleatorio, alta de evento y reclamante, adjuntos, riesgo y alerta inicial, auditoría/outbox/idempotencia atómicos. Inicializar objetivos SLA conforme a política seed y recepción, sin esperar a G06. |
| P04-FE | FE | 5 | Wizard datos reclamante/paciente, hecho y riesgo, revisión, envío, comprobante y recuperación de envío incierto. |
| P04-QA | QA | 3 | Probar mínimo/condicionales, alta concurrente y replay, alerta crítica, pérdida de conexión y no duplicación. |

**Operaciones API:** createComplaint

### P05 · Seguimiento externo y representación restringida (P0)
Reclamante: consultar estado y respuesta sin ver contenido interno o ajeno.

**Épica:** Portal externo y seguimiento | **Dependencias:** P02, P04, A02 | **Fuentes:** EXT-04,05; HU-04,06; RB-08,16,20

**Aceptación:** Número + sesión válida obligatorios; solo proyección externa autorizada; respuesta sensible no visible si falta representación.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| P05-BE | BE | 3 | Implementar PublicComplaint, mapeo de estados, filtro de representación y descarga pública autorizada; no enviar texto original ni datos clínicos por defecto. |
| P05-FE | FE | 3 | Vista de seguimiento, timeline, respuesta autorizada, demora, estados vacíos y sesión vencida. |
| P05-QA | QA | 2 | Probar tercero sin grant, números cruzados, notas privadas y archivos no visibles. |

**Operaciones API:** getPublicComplaint, downloadPublicAttachment

### G01 · Clasificación y marcadores de riesgo (P0)
Operador: clasificar categoría/prioridad/sensibilidad y registrar riesgos.

**Épica:** Gestión operativa y SLA | **Dependencias:** A05, P04 | **Fuentes:** INT-04; HU-10; RB-04,05,09,18,19

**Aceptación:** Sin categoría/prioridad no deriva; prioridad crítica por riesgo actual; cambios justificados y auditados; control de versión.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| G01-BE | BE | 4 | Implementar clasificación vigente y riesgos alta/clear con motivo, reglas de categoría, revisión de riesgo e invalidación de aprobaciones. |
| G01-FE | FE | 3 | Formulario e historial de clasificación, riesgo explícito, escalamiento y conflictos. |
| G01-QA | QA | 2 | Probar una clasificación vigente, reducción de prioridad autorizada, riesgo activo y revisión invalidada. |

**Operaciones API:** listClassifications, classifyComplaint, listRisks, markRisk, clearRisk

## S05 — Gestión operativa
Derivaciones, informes, representación, SLA y adjuntos internos

### G04 · Decisión de representación (P0)
Revisor autorizado: validar alcance de representación con evidencia y revocación.

**Épica:** Identidad, permisos y auditoría | **Dependencias:** P05, A02 | **Fuentes:** INT-03; EXT-05; RB-08,20

**Aceptación:** Verificar email no equivale a representación; cambios afectan proyección y descarga inmediatamente; todo queda auditado.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| G04-BE | BE | 3 | Implementar representación pendiente/concedida/rechazada/revocada, scope y vigencia; vincular evidencia del caso. |
| G04-FE | FE | 2 | Panel representación con motivo, alcance, expiración y restricciones visibles. |
| G04-QA | QA | 2 | Probar grant vencido/revocado y divulgación no autorizada. |

**Operaciones API:** listRepresentations, decideRepresentation

### G02 · Derivar, aceptar y rechazar asignación (P0)
Operador y responsable de área: gestionar una derivación operativa vigente.

**Épica:** Gestión operativa y SLA | **Dependencias:** G01, A02 | **Fuentes:** INT-05; HU-11,12; RB-04,19

**Aceptación:** Una asignación vigente; área y motivo obligatorios; plazo no extiende SLA global; área ajena no accede ni acepta.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| G02-BE | BE | 4 | Implementar asignación única, validación área/cola/responsable de sede, aceptar/rechazar con motivo y reasignación transaccional. |
| G02-FE | FE | 4 | Panel derivaciones, responsable, motivo, plazo, aceptar/rechazar y filtros mis casos. |
| G02-QA | QA | 2 | Probar asignación concurrente, otra sede, rechazo y devolución a revisión. |

**Operaciones API:** listAssignments, assignComplaint, acceptAssignment, rejectAssignment

### G05 · Adjuntos internos y concesión de acceso (P0)
Personal autorizado: compartir evidencia de forma trazable y mínima.

**Épica:** Evidencia y almacenamiento seguro | **Dependencias:** P03, A02, G04 | **Fuentes:** INT-03; RB-08,13; ADR-006

**Aceptación:** Solo objeto limpio y autorizado; toda descarga/acceso sensible auditado; revocar bloquea descarga posterior.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| G05-BE | BE | 4 | Implementar lista/carga interna, descarga por API y grants con expiración/revocación, controles de sensibilidad y auditoría. |
| G05-FE | FE | 3 | Pestaña adjuntos, visibilidad, carga, descarga, concesión y revocación. |
| G05-QA | QA | 2 | Probar acceso directo, grant ajeno, vencido, no limpio y cruce de casos. |

**Operaciones API:** listInternalAttachments, createInternalAttachment, downloadInternalAttachment, listAttachmentGrants, grantAttachment, revokeAttachmentGrant

### G03 · Informe de área y retorno al operador (P0)
Responsable de área: documentar investigación sin publicar al paciente.

**Épica:** Gestión operativa y SLA | **Dependencias:** G02 | **Fuentes:** INT-06; HU-13; RB-03,16

**Aceptación:** Informe registrado con actor/fecha; retorno auditado; informe no aparece en portal; transición validada.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| G03-BE | BE | 3 | Implementar informes internos, listar y devolver asignación con motivo; preservar historial y controles de estado. |
| G03-FE | FE | 3 | Editor de informe, retorno al operador, historial y separación explícita de visibilidad. |
| G03-QA | QA | 1 | Probar área incorrecta y ausencia de informe/publicación indebida. |

**Operaciones API:** listReports, createAreaReport, returnAssignment

### G06 · SLA de primera respuesta, resolución y alertas (P0)
Supervisor: identificar vencimientos y confirmar alertas críticas.

**Épica:** Gestión operativa y SLA | **Dependencias:** G01, G02, A04, F06 | **Fuentes:** INT-10; HU-17,22; RB-05,06; ADR-009

**Aceptación:** Vencido es atributo; acuse automático no cumple primera respuesta; no pausa automática; crítica persistente y fallback operativo definido antes de producción.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| G06-BE | BE | 5 | Implementar calendarios versionados, objetivos separados desde recepción, recálculo motivado, seguimiento crítico, worker y ack humano; reconciliar objetivos provisionales del alta. |
| G06-FE | FE | 3 | Indicadores de SLA, lista alertas, filtro y acuse sin confundir con cierre. |
| G06-QA | QA | 3 | Probar feriados, cambio prioridad, vencimiento, caída worker, ack y notificación fallida. |

**Operaciones API:** listSlaObjectives, listAlerts, ackAlert

## S06 — Respuesta y revisión
Notas, versiones, aprobación y publicación

### R01 · Notas, mensajes y avisos externos (P0)
Operador: comunicar sin mezclar notas privadas con avisos públicos.

**Épica:** Comunicaciones, aprobación y cierre | **Dependencias:** G03, G04 | **Fuentes:** INT-03,07; RB-07,16

**Aceptación:** Proyecciones independientes; avisos se limitan al contenido autorizado; historial y auditoría preservados.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| R01-BE | BE | 3 | Implementar listados de notas/mensajes y creación de notas/avisos allowlist; avisos no eluden revisión de casos sensibles. |
| R01-FE | FE | 3 | Pestaña comunicaciones con editor separado y advertencias de visibilidad. |
| R01-QA | QA | 2 | Probar que notas e informes nunca se exponen, ni por aviso ni email. |

**Operaciones API:** listInternalNotes, createInternalNote, listPublicMessages, publishNotice

### R02 · Versiones de respuesta y preparación de publicación (P0)
Operador: redactar y revisar una versión de respuesta institucional.

**Épica:** Comunicaciones, aprobación y cierre | **Dependencias:** R01, G03 | **Fuentes:** INT-07; HU-14; RB-07,09,18

**Aceptación:** Versión inmutable y nueva versión al editar; checklist visible; publicación deshabilitada hasta aprobación integrada en R03.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| R02-BE | BE | 4 | Crear/listar versiones inmutables y preparar policy de publicación; no habilitar el comando publish hasta R03. |
| R02-FE | FE | 4 | Editor plano, historial, vista previa, checklist, estado de aprobación y nueva versión. |
| R02-QA | QA | 2 | Probar edición mediante nueva versión, invariantes y aislamiento de texto. |

**Operaciones API:** listResponseVersions, createResponseVersion

### R03 · Aprobación especializada y publicación (P0)
Supervisor/revisor: decidir sobre la versión y riesgo vigentes sin autoaprobación.

**Épica:** Comunicaciones, aprobación y cierre | **Dependencias:** R02, G01, G04 | **Fuentes:** INT-08; HU-15; RB-09,18

**Aceptación:** Toda aprobación vincula versión/revisión y especialidad; legal requiere revisor legal; aprobación vieja no sirve; publicación falla si falta aprobación. Versión publicada inmutable; aviso por email sin datos sensibles; portal refleja respuesta autorizada.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| R03-BE | BE | 4 | Implementar approvals por scope, autor distinto, grants vigentes, review_revision, rechazo motivado y policy de publicación. Publicar versión autorizada transaccionalmente con mensaje público, SLA de respuesta sustantiva y outbox. |
| R03-FE | FE | 3 | Panel aprobación con especialidades, revisión, decisión, motivo y bloqueo de publicar. Confirmación y resultado de publicación. |
| R03-QA | QA | 3 | Probar autor autoaprobando, reviewer revocado, cambios de texto/riesgo y scopes faltantes. Verificar publicación repetida, PII y proyección externa. |

**Operaciones API:** listResponseApprovals, approveResponse, publishResponse

## S07 — Cierre
Propuestas, aprobación, cierre y rechazo

### R04 · Propuesta y aprobación de cierre (P0)
Supervisor: aprobar el cierre independiente de la respuesta.

**Épica:** Comunicaciones, aprobación y cierre | **Dependencias:** R03 | **Fuentes:** INT-08,09; RB-09,14,18

**Aceptación:** Cierre sensible requiere su aprobación específica; causa o justificación y resolución obligatorias; no autoaprobación.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| R04-BE | BE | 4 | Crear/listar propuestas de cierre, registrar aprobaciones separadas y validar invariantes, excepciones motivadas y vigencia. |
| R04-FE | FE | 3 | Formulario causa, acción, tipo, propuesta y revisión especializada de cierre. |
| R04-QA | QA | 2 | Probar propuesta modificada, aprobación de respuesta reutilizada, scope ausente y excepción no autorizada. |

**Operaciones API:** listClosureProposals, proposeClosure, listClosureApprovals, approveClosure

### R05 · Cierre efectivo y rechazo de admisión (P0)
Operador: cerrar caso simple o rechazar con trazabilidad y vínculo de duplicado.

**Épica:** Comunicaciones, aprobación y cierre | **Dependencias:** R04, G06 | **Fuentes:** INT-09; HU-16; RB-14,15,17,19

**Aceptación:** No cierre automático por silencio; rechazo no borra evidencia; cierre requiere respuesta publicada salvo excepción autorizada; resolución visible solo conforme permisos.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| R05-BE | BE | 4 | Implementar close/reject, propuesta vigente, estado/resolución/SLA/auditoría/outbox atómicos, excepción autorizada y vínculo duplicado. |
| R05-FE | FE | 3 | Confirmar cierre/rechazo con motivo, resolución y vínculo; mostrar estado terminal y restricciones. |
| R05-QA | QA | 2 | Probar cierre sin respuesta/aprobación, duplicado, reintento y transición inválida. |

**Operaciones API:** closeComplaint, rejectComplaint

## S08 — Gate P0
E2E, seguridad, recuperación y UAT de núcleo

### Q01 · Gate funcional P0 y consistencia de contratos (P0)
Equipo QA: demostrar el flujo completo con usuarios sintéticos y PostgreSQL real.

**Épica:** Validación, seguridad y entrega | **Dependencias:** R05, G05, P05, R03, G06 | **Fuentes:** RB-01–11,13–20; EXT-01–05; INT-01–10; API §10

**Aceptación:** 59 operaciones P0 cubiertas por contrato y autorización; E2E normal/crítico pasa; defectos críticos/altos bloquean hito; sin datos reales.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| Q01-BE | BE | 3 | Completar tests de integración/contrato y reparar discrepancias P0, incluyendo transacción y jobs. |
| Q01-FE | FE | 3 | Integrar clientes generados y recorrer errores, estados, sesión, conflictos y adjuntos en ambas SPA. |
| Q01-QA | QA | 5 | Automatizar E2E P0 normal/crítico, representación, reintentos, permisos y concurrencia; adjuntar resultados. |

**Operaciones API:** Transversal / sin endpoint propio

### Q02 · Hardening, recuperación y staging P0 (P0)
Equipo plataforma: desplegar y recuperar sin exponer información.

**Épica:** Validación, seguridad y entrega | **Dependencias:** A04, F03, R05 | **Fuentes:** Arquitectura §8,10–12,15; RB-08,13

**Aceptación:** Restore medido; SLO/RPO/RTO se comparan con objetivos aprobados; sin vulnerabilidades críticas/altas abiertas; staging no contiene datos reales.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| Q02-OPS | OPS | 6 | Configurar staging HTTPS/WAF, secretos, redes privadas, backups/PITR, observabilidad, alertas y despliegue/rollback; ejecutar restore. |
| Q02-BE | BE | 3 | Revisar amenazas BOLA/CSRF/XSS, cifrado/HMAC y redacción, TTL y retención, corregir hallazgos. |
| Q02-QA | QA | 4 | Pruebas negativas, abuso, carga provisional y fallos de servicios; verificar evidencia de recuperación. |

**Operaciones API:** Transversal / sin endpoint propio

### Q03 · Accesibilidad y aceptación operativa P0 (P0)
Paciente y personal: completar los recorridos esenciales con accesibilidad y procedimientos definidos.

**Épica:** Validación, seguridad y entrega | **Dependencias:** F01, R05 | **Fuentes:** UX §6,8; funcional §9,11; arquitectura §15

**Aceptación:** UAT P0 y resultados accesibilidad documentados; sin bloqueo crítico; cobertura crítica y fallback verificados o gate de producción cerrado.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| Q03-FE | FE | 3 | Corregir reflow, foco, teclado, etiquetas, OTP accesible, lectores de pantalla y contraste en vistas P0. |
| Q03-QA | QA | 3 | Auditar recorridos P0 con axe y revisión manual; UAT con usuarios y simulacro de alerta crítica. |
| Q03-OPS | OPS | 1 | Documentar soporte, escalamiento, capacitación y decisiones pendientes. |

**Operaciones API:** Transversal / sin endpoint propio

## S09 — Operación P1 I
Solicitudes de información y catálogos

### I01 · Migración P1 de solicitudes y archivos (P1)
Equipo técnico: garantizar vínculos de evidencia adicionales dentro del mismo caso.

**Épica:** Información adicional | **Dependencias:** Q01, F03, Q02, Q03 | **Fuentes:** API §9 gap 3; EXT-06; RB-13,15,16

**Aceptación:** No se puede asociar adjunto de otro caso; una solicitud activa; baseline inalterado.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| I01-BE | BE | 3 | Añadir FK compuestas a information_requests/public_messages, índice solicitud abierta y actualizar Prisma con nueva migración. |
| I01-QA | QA | 2 | Probar FK cruzadas, dos solicitudes simultáneas y rollback. |

**Operaciones API:** Transversal / sin endpoint propio

### I03 · Administración de sedes, servicios, áreas y categorías (P1)
Administrador: mantener catálogos sin romper históricos.

**Épica:** Administración institucional | **Dependencias:** Q01, F06, Q02, Q03 | **Fuentes:** INT-12; HU-20,21; RB-11

**Aceptación:** No se elimina ni mueve entidad histórica; actualización obsoleta rechazada; cambios auditados; admin sin casos.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| I03-BE | BE | 4 | Implementar 16 operaciones admin, ETag bajo lock, código/sede inmutables, desactivar y validar dependencias. |
| I03-FE | FE | 4 | Tablas y formularios de cuatro catálogos, cursor, ETag, confirmación de desactivación. |
| I03-QA | QA | 2 | Probar If-Match 412, duplicado, histórico y área con sede incorrecta. |

**Operaciones API:** listAdminSites, createAdminSite, getAdminSite, updateAdminSite, listAdminServices, createAdminService, getAdminService, updateAdminService, listAdminAreas, createAdminArea, getAdminArea, updateAdminArea, listAdminCategorys, createAdminCategory, getAdminCategory, updateAdminCategory

### I02 · Solicitar información y contestar (P1)
Operador/reclamante: intercambiar datos adicionales con plazo sin perder estado anterior.

**Épica:** Información adicional | **Dependencias:** I01, P05, R01 | **Fuentes:** EXT-06; INT-03; HU-05; RB-15,16

**Aceptación:** Solicitud visible a titular autorizado; respuesta restaura estado válido; no cierre automático por falta de respuesta; feature flag P1.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| I02-BE | BE | 4 | Implementar solicitud/listado/cancelación, respuesta pública y upload de seguimiento, asociación a mensaje, reanudación sin pausa automática. |
| I02-FE | FE | 4 | Solicitud interna, plazo y estado, formulario externo con archivos y respuesta, confirmación/cancelación. |
| I02-QA | QA | 3 | Probar solicitud abierta, plazo, sesión de otro caso, archivos y retorno a estado previo. |

**Operaciones API:** createTrackingUpload, getTrackingUpload, respondToInformation, listInformationRequests, requestInformation, cancelInformationRequest

## S10 — Operación P1 II
Acceso admin, SLA, indicadores, auditoría y exportaciones

### I06 · Dashboard agregado y drill-down (P1)
Supervisor: monitorear casos abiertos, críticos y vencidos por dimensión autorizada.

**Épica:** Indicadores, auditoría y exportaciones | **Dependencias:** G06, Q01, Q02, Q03 | **Fuentes:** INT-11; HU-17; RB-10; funcional §10

**Aceptación:** Totales reproducibles con criterios definidos; sin doble conteo; vencimiento actual distinto del histórico; autorización antes de agregación.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| I06-BE | BE | 3 | Implementar dashboard con conteos distintos y métricas por estado/prioridad/categoría/área, filtros y fecha de corte. |
| I06-FE | FE | 3 | Tarjetas y gráficos accesibles con filtros, fecha de corte y drill-down autorizado. |
| I06-QA | QA | 2 | Contrastar agregados con fixtures y comprobar ausencia de PII y conteo fuera de ámbito. |

**Operaciones API:** getDashboard

### I07 · Consulta de auditoría (P1)
Auditor: revisar eventos sin modificar datos.

**Épica:** Indicadores, auditoría y exportaciones | **Dependencias:** A03, Q01, Q02, Q03 | **Fuentes:** INT-13; HU-18; RB-03,08

**Aceptación:** Solo eventos autorizados; cursor y ámbito correctos; no se permite editar ni borrar.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| I07-BE | BE | 2 | Implementar consulta de eventos con filtros/cursor, ámbito y metadatos minimizados. |
| I07-FE | FE | 2 | Pantalla auditoría e historial con filtros y correlación sin edición. |
| I07-QA | QA | 2 | Probar rol lectura, intento de modificación y ocultación de PII. |

**Operaciones API:** listAuditEvents

### I04 · Usuarios, roles, permisos y ámbitos (P1)
Administrador: aprovisionar y revocar acceso sin escalamiento indebido.

**Épica:** Administración institucional | **Dependencias:** I03, A02 | **Fuentes:** INT-12; HU-19,23; RB-08,11

**Aceptación:** No crear roles arbitrarios desde UI; IdP administra contraseña; permisos se aplican antes de próximas consultas; auditoría de cambios.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| I04-BE | BE | 5 | Implementar usuarios y access/roles/permissions (10 operaciones), validación de ámbitos y grants, segregación, revocación de sesiones. |
| I04-FE | FE | 4 | Usuarios, asignación de roles, sedes/áreas/grants y matriz de capacidades con revisión. |
| I04-QA | QA | 3 | Probar autoescalamiento, cambios de ámbito, desactivación y revocación inmediata. |

**Operaciones API:** listAdminUsers, createAdminUser, getAdminUser, updateAdminUser, listAdminRoles, listAdminPermissions, getUserAccess, replaceUserAccess, getRoleAccess, replaceRoleAccess

### I05 · Administrar calendarios y políticas SLA (P1)
Administrador: versionar horarios y políticas sin reescribir vencimientos históricos.

**Épica:** Administración institucional | **Dependencias:** I03, G06 | **Fuentes:** INT-12; HU-22; RB-06,11

**Aceptación:** Cambios aplican según política explícita; histórico conserva versión; configuración sin permiso se deniega.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| I05-BE | BE | 3 | Implementar cuatro operaciones de calendarios/políticas, validación de ventanas y conflicto, nueva versión. |
| I05-FE | FE | 3 | Formularios zona horaria, horarios, feriados, prioridad y duración, vista revisiones. |
| I05-QA | QA | 2 | Probar superposición, calendarios no válidos y preservación de objetivos históricos. |

**Operaciones API:** listCalendars, createCalendarRevision, listSlaPolicys, createSlaPolicyRevision

### I08 · Migración y exportación asíncrona (P1)
Supervisor/auditor: solicitar CSV minimizado y descargarlo con permiso vigente.

**Épica:** Indicadores, auditoría y exportaciones | **Dependencias:** I06, A04, F03 | **Fuentes:** INT-14; RB-08,10,13; API §9 gap 2

**Aceptación:** Job/archivo vinculados a solicitante; no descarga caducada ni fuera de ámbito; CSV neutraliza fórmulas; exportación auditada.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| I08-BE | BE | 5 | Crear export_requests y actualizar Prisma; job con filtros/scope hash, storage privado, expiración/limpieza y reautorización de descarga. |
| I08-FE | FE | 3 | Formulario exportación, estado job y descarga habilitada solo al completar. |
| I08-QA | QA | 3 | Probar expiración, cambio de permisos, fórmula CSV, fuga de PII y fallo job. |

**Operaciones API:** createExport, getExport, downloadExport

## S11 — Gate v1.0
Regresión, UAT, despliegue controlado

### I09 · Gate MVP P1 y preparación de producción (P1)
Equipo de entrega: liberar versión completa con evidencia y control de cambios.

**Épica:** Validación, seguridad y entrega | **Dependencias:** I02, I04, I05, I06, I07, I08, Q02, Q03 | **Fuentes:** Arquitectura §11,12,15; funcional §9,11; API §10; UX §6

**Aceptación:** P0 no regresa; P1 habilitado solo tras pruebas; decisiones institucionales aprobadas, restore y seguridad aceptados; despliegue real únicamente con autorización.

| Subtarea | Perfil | Jornadas | Trabajo |
|---|---|---:|---|
| I09-BE | BE | 3 | Resolver defectos de integración P1, verificar migraciones upgrade y compatibilidad contrato. |
| I09-FE | FE | 2 | Corregir accesibilidad y errores P1, estados y navegación; verificar responsive. |
| I09-QA | QA | 5 | Ejecutar regresión E2E P0/P1, contrato 100 operaciones, permisos, UAT y matriz de evidencias. |
| I09-OPS | OPS | 3 | Preparar release, backup/restore, checklist legal/institucional, runbooks, smoke y aprobación de go/no-go. |

**Operaciones API:** Transversal / sin endpoint propio

## Actualización Sprint 5 — v0.5.0
G02–G06: código incorporado, estado In Progress, integración pendiente. Ver [estado-sprint5.md](estado-sprint5.md). Las historias anteriores conservan sus criterios de aceptación.

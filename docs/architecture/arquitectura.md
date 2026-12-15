# Arquitectura técnica — Gestión de reclamos sanitarios

**Versión:** 1.0 · Propuesta para validación · 14/12/2026  
**Base:** `especificacion_funcional_mvp_v1.md`, secciones 1–14.  
**Alcance:** MVP P0/P1; reapertura formal, encuesta, integraciones clínicas y automatización avanzada quedan P2. No es código ejecutable ni un diseño físico definitivo de base de datos.

## 1. Resumen y supuestos

Monolito modular TypeScript, monorepositorio, dos SPA React independientes, una API NestJS y un worker NestJS independiente del proceso HTTP. PostgreSQL es la fuente de verdad. Los adjuntos se almacenan en un servicio de objetos privado. La identidad interna se delega a un IdP OIDC con MFA. Los usuarios externos no necesitan cuenta; verifican contacto y obtienen una sesión limitada al reclamo. La entrega asincrónica se resuelve con outbox transaccional y trabajos persistentes en PostgreSQL, sin Redis inicialmente.

Se presupone una institución con varias sedes y áreas, no un SaaS multiempresa. Cada sede y área será un alcance de autorización, no un tenant independiente. Si se requiere operar distintas personas jurídicas, debe redefinirse aislamiento, claves, identidad, respaldos y modelo de datos antes de producir. No se replica un padrón clínico ni se conecta el HIS. El volumen, presupuesto, ubicación de datos y cobertura de alertas no están definidos: las capacidades y objetivos de operación siguientes son propuestas de arranque, no garantías.

## 2. Stack y alternativas

| Componente | Selección | Razón / límite |
|---|---|---|
| Runtime y lenguaje | Node.js LTS + TypeScript estricto | Un lenguaje, ecosistema HTTP y async; CPU intensiva fuera del proceso API |
| Portal/backoffice | React + Vite | SPA independientes; SEO no es objetivo crítico; portal mobile-first |
| UI | Tailwind CSS + shadcn/ui | Componentes compartidos; accesibilidad debe probarse, no viene garantizada |
| Datos remotos | TanStack Query | Caché e invalidación; borrar caché al salir/cambiar identidad, no persistir PHI en navegador |
| Formularios | React Hook Form + Zod | Validación UX; reglas de negocio repetidas en servidor, que es autoridad |
| Backend | NestJS | Módulos, DI, guards, pipes y testing |
| Persistencia | PostgreSQL + Prisma | Transacciones, restricciones e índices; SQL parametrizado para funciones no expresables en ORM |
| API | REST versionada + OpenAPI | SDK generado; contratos públicos e internos separados |
| Identidad interna | OIDC Authorization Code + PKCE, IdP con MFA | Preferir proveedor institucional existente; Keycloak como alternativa autogestionada |
| Sesiones | Cookie opaca y almacén PostgreSQL | Revocación y alcance servidor; no tokens de identidad en localStorage |
| Tareas | Worker + outbox/cola PostgreSQL | No hay doble escritura BD/cola; reintentos y reconciliación |
| Archivos | S3 compatible, antivirus ClamAV o equivalente | Cuarentena y promoción; local mediante emulador S3 sin datos reales |
| Email | Adaptador SMTP/API transaccional aprobado | Notificación sin información clínica; verificar contratos y entrega |
| Calidad | Vitest, Jest, Playwright, Testcontainers | Tests front, dominio, integraciones reales y flujos E2E |
| Observabilidad | OpenTelemetry + Pino | Logs estructurados, métricas y trazas con redacción |
| Entrega | pnpm Workspaces, Turborepo, Docker, GitHub Actions | Reproducibilidad, CI selectiva, artefactos inmutables |

Alternativas descartadas por ahora: microservicios (transacciones distribuidas, operación y despliegues excesivos), monolito sin fronteras (acoplamiento), motor BPM (workflow acotado), Redis/BullMQ (dependencia extra; posible evolución), Elasticsearch (búsqueda SQL suficiente hasta medición), Kubernetes (no justificado sin plataforma corporativa). Prisma no reemplaza restricciones SQL ni políticas de autorización; emplear migraciones SQL revisadas cuando sea necesario. Fijar versiones compatibles y soportadas, lockfile e imágenes por digest; no adoptar etiquetas `latest` en producción.

## 3. Arquitectura lógica y física

### 3.1 Contexto

```mermaid
flowchart LR
  P[Paciente o representante] --> X[Portal externo]
  E[Personal institucional] --> B[Backoffice]
  X --> S[Sistema de reclamos]
  B --> S
  S <--> I[IdP institucional OIDC]
  S --> M[Proveedor de email aprobado]
  S --> O[Almacenamiento privado de objetos]
  S --> C[Responsables de calidad y escalamiento]
```

### 3.2 Contenedores y fronteras

```mermaid
flowchart TB
  subgraph Internet
    U[Usuario externo]
    T[Personal autorizado]
  end
  subgraph Edge[Perímetro TLS y WAF]
    PE[portal.clinica.example]
    BI[gestion.clinica.example]
  end
  U --> PE
  T --> BI
  PE --> F1[SPA Portal]
  BI --> F2[SPA Backoffice]
  PE -->|/api/v1/public| API
  BI -->|/api/v1/internal y auth| API
  subgraph Private[Red privada de aplicación]
    API[NestJS API y BFF de identidad]
    W[NestJS Worker]
    AV[Scanner aislado]
    DB[(PostgreSQL)]
    Q[(Objetos en cuarentena)]
    S[(Objetos limpios privados)]
    K[Gestor de secretos y KMS]
    API --> DB
    W --> DB
    API --> Q
    W --> AV
    AV --> Q
    W --> S
    API --> S
    API --> K
    W --> K
  end
  API <-->|OIDC servidor| I[IdP]
  T <-->|Autenticación y MFA| I
  W --> M[Email aprobado]
  API --> L[Observabilidad restringida]
  W --> L
```

Los navegadores llaman a `/api` de su mismo origen mediante proxy inverso; no acceden directamente a BD ni buckets. Rutas y hosts ilustrativos. El host público no enruta endpoints internos, pero esta barrera no sustituye la autorización. La API valida sesión y contexto en cada request. El backoffice puede restringirse por VPN/ZTNA según operación institucional. El IdP puede ser externo o corporativo y tiene su propio flujo de autenticación. La API y worker pueden desplegarse y escalarse por separado desde el mismo código y release. No se requieren WebSockets; polling razonable del backoffice, con refresco e indicadores de última actualización.

### 3.3 Capas y dependencias

```mermaid
flowchart TD
  HTTP[Controllers y DTO] --> APP[Casos de uso]
  APP --> DOM[Dominio y políticas]
  APP --> PORT[Puertos de persistencia y servicios]
  INF[Adaptadores Prisma, objetos, OIDC, email] -. implementan .-> PORT
  WORK[Handlers del worker] --> APP
  APP --> AUD[Auditoría y outbox en transacción]
```

Dominio sin dependencias de NestJS, Prisma ni HTTP. Aplicación orquesta autorización, transacción y reglas; infraestructura adapta dependencias. Controllers delgados, sin acceso directo a Prisma. Evitar repositorios genéricos y CQRS/event sourcing innecesarios: separar comandos y consultas por casos de uso sin duplicar almacenes. Los módulos exponen servicios de aplicación o puertos, no entidades Prisma; las dependencias deben ser acíclicas. `complaints` orquesta el cambio de estado; otros módulos no editan su estado directamente.

## 4. Estructura propuesta del repositorio

```text
reclamos-salud/
├── apps/
│   ├── portal/                  # SPA externa
│   │   └── src/{app,features,routes,services}/
│   ├── backoffice/              # SPA interna
│   │   └── src/{app,features,routes,services}/
│   ├── api/
│   │   └── src/{main.ts,app.module.ts,http,config}/
│   └── worker/
│       └── src/{main.ts,worker.module.ts,jobs}/
├── packages/
│   ├── backend/                 # módulos de negocio compartidos API/worker
│   │   └── src/modules/
│   │       ├── identity/
│   │       ├── access-control/
│   │       ├── organization/
│   │       ├── complaints/
│   │       ├── classification/
│   │       ├── assignments/
│   │       ├── communications/
│   │       ├── approvals/
│   │       ├── sla/
│   │       ├── attachments/
│   │       ├── notifications/
│   │       ├── audit/
│   │       └── reporting/
│   ├── database/                # prisma/schema.prisma, migrations/, seed/
│   ├── contracts/               # OpenAPI y tipos públicos/internos generados
│   ├── api-client/              # clientes tipados generados
│   ├── ui/                      # componentes accesibles, tokens visuales
│   ├── config/                  # TS/ESLint/configuración común
│   └── test-utils/              # factories sintéticas
├── infra/
│   ├── compose/                 # local: BD, S3 simulado, SMTP capturador, IdP
│   ├── docker/                  # Dockerfiles multi-stage
│   └── deployment/              # IaC tras elegir proveedor
├── docs/
│   ├── product/especificacion_funcional_mvp_v1.md
│   ├── architecture/arquitectura_tecnica_mvp_v1.md
│   ├── adr/
│   ├── security/
│   └── runbooks/
├── tests/e2e/
├── .github/workflows/
├── .env.example                 # solo nombres y ejemplos no secretos
├── pnpm-workspace.yaml
├── pnpm-lock.yaml
└── turbo.json
```

Patrón dentro de un módulo (aplicarlo según complejidad): `domain/{entities,policies,errors}`, `application/{use-cases,ports}`, `infrastructure/{repositories,adapters}`, `*.module.ts`, `index.ts` con exports explícitos. Adaptadores HTTP y DTO se ubican en `apps/api/src/http/<module>`. El worker no inicia servidor de negocio ni endpoints públicos. Los paquetes frontend no importan `backend` ni `database`; reglas de dominio y modelos internos no se distribuyen al browser. OpenAPI público/interno generado y versionado en CI, no incluye propiedades privadas en esquemas públicos.

## 5. Módulos y propiedad funcional

| Módulo | Responsabilidad | Requisitos funcionales | Fase |
|---|---|---|---|
| Identity | Sesión personal, IdP, OTP y sesión externa de alcance limitado | EXT-04, INT-01 | P0 |
| Access control | RBAC + contexto de área, sensibilidad, representación, identidad y acción | RB-08/20 | P0 |
| Organization | Usuarios, sedes, servicios, áreas, roles, categorías | INT-12, RB-11 | P0 seed seguro; P1 interfaz |
| Complaints | Alta, identidad del reclamo, texto original, transiciones, rechazo, resolución y cierre | EXT-02/03/05, INT-02/03/09, RB-01/02/14/17/19 | P0 |
| Classification | Categoría, prioridad, sensibilidad, marcadores y versiones | INT-04, RB-04/05 | P0 |
| Assignments | Derivación, aceptación, rechazo, reasignación, informe del área | INT-05/06, RB-04 | P0 |
| Communications | Notas internas, respuesta versionada, publicación, historial público, solicitudes adicionales | INT-07, EXT-05/06, RB-07/16 | P0 respuesta; P1 solicitudes |
| Approvals | Decisión sobre versión, autorizaciones especializadas y validación de cierre | INT-08, RB-09/18 | P0 |
| SLA | Políticas, calendarios, objetivos, vencimientos, incumplimientos históricos | INT-10, RB-05/06 | P0 |
| Attachments | Ingreso, análisis, permisos, metadatos y descargas | EXT-02, RB-13 | P0 |
| Notifications | Outbox, envío de avisos, intentos, escalamiento y confirmación de alertas | EXT-03, INT-10 | P0 |
| Audit | Registro de operaciones y accesos, consultas controladas | INT-13, RB-03 | P0 registro; P1 interfaz |
| Reporting | KPIs, filtros, agregaciones y exportaciones | INT-11/14, RB-10 | P1 |

`reapertura`, `survey`, `CAPA`, integraciones y reglas IA no tendrán módulos activos en el MVP. Reservar extensibilidad, no implementar funcionalidades inactivas. Los estados se gestionan por comandos, no mediante un endpoint genérico de edición de estado.

## 6. Persistencia e invariantes

Modelo lógico previo al ERD físico: `complaints`, `claimants`, `affected_patients`, `representation_grants`, `events`, `classifications`, `assignments`, `area_reports`, `internal_notes`, `public_messages`, `response_versions`, `approvals`, `resolutions`, `attachments`, `sla_policies`, `business_calendars`, `sla_objectives`, `sla_events`, `users`, `roles`, `user_roles`, `user_area_memberships`, `sites`, `services`, `categories`, `sessions`, `verification_challenges`, `audit_events`, `outbox_events`, `jobs`, `notification_attempts`, `alert_acknowledgments`, `idempotency_keys`. Los nombres no constituyen un esquema definitivo.

- UUID aleatorio interno; número público único aleatorio de suficiente entropía (p. ej. base32 de 80 bits), no credencial ni ID secuencial enumerable. Relaciones y unicidad impuestas por BD. Fecha UTC (`timestamptz`), fechas civiles separadas y zona `America/Argentina/Buenos_Aires` configurable.
- `complaints.version` para concurrencia optimista; comandos críticos bloquean/actualizan el agregado dentro de una transacción. Conflicto devuelve 409 y no sobrescribe. Todas las modificaciones de aprobaciones, asignaciones y clasificación que afectan invariantes serializan sobre el mismo agregado. Reintentar conflictos transitorios de forma acotada e idempotente.
- Índice parcial único de asignación activa por caso; historial de asignaciones y clasificaciones. Vigencia de catálogos y políticas con versionado. El informe de área no se publica automáticamente.
- Texto original, respuestas publicadas y decisiones de auditoría inmutables en operación ordinaria. Separar permisos SQL de lectura/escritura, triggers o tablas append-only donde corresponda. Retención legítima y correcciones autorizadas se diseñan con política institucional; no prometer inmutabilidad absoluta contra administrador de BD.
- Estados principales: NUEVO, EN_REVISION, DERIVADO, EN_GESTION, RESPONDIDO, CERRADO, RECHAZADO; P1 PENDIENTE_INFORMACION con retorno a estado previo; P2 REABIERTO. Vencido y escalado son atributos/eventos relacionados; aprobación y escaneo tienen sus propias máquinas de estado.
- Índices por número público, `estado/prioridad/sede/area`, responsable, fechas, objetivos pendientes y disponibilidad de jobs; revisar con EXPLAIN y volumen real. No crear índices de texto clínico indiscriminados. Paginación cursor por orden estable `(created_at,id)`; filtros permitidos por política.
- Una BD con roles separados: migrator, API, worker, readonly operacional restringido, backups. Auditoría solo INSERT para runtime y SELECT autorizado. No exponer PostgreSQL públicamente. RLS como defensa adicional evaluable; no asumir que Prisma/roles de BD resuelven autorización de objeto. Si se usa RLS con pool, contexto por transacción y pruebas de aislamiento.

### 6.1 Transacción crítica

```mermaid
sequenceDiagram
  participant O as Operador
  participant A as API
  participant P as PostgreSQL
  participant W as Worker
  participant E as Email
  O->>A: Publicar respuesta con versión esperada
  A->>P: BEGIN; bloquear agregado y cargar permisos
  A->>A: Verificar estado, sensibilidad y aprobación vigente
  alt Precondiciones válidas
    A->>P: Guardar respuesta, estado, auditoría y outbox
    A->>P: COMMIT
    A-->>O: Publicación confirmada en portal
    W->>P: Reclamar trabajo persistente
    W->>E: Aviso genérico (sin datos clínicos)
    W->>P: Registrar intento y resultado
  else Conflicto o autorización insuficiente
    A->>P: ROLLBACK
    A-->>O: Error 409 o 403
  end
```

No llamar a email, IdP ni almacenamiento dentro de una transacción larga. El éxito de la publicación no depende del email; el resultado del aviso es observable por separado. Si la versión se modifica, su aprobación deja de ser válida. Una aprobación especializada debe vincularse al caso, versión de respuesta y alcance/política aplicable; cambios de riesgo invalidan la autorización previa. El cierre crítico valida sus requisitos propios y decisión habilitante, no reutiliza ciegamente aprobación de un texto.

## 7. API y contratos iniciales

Prefijos `/api/v1/public` y `/api/v1/internal`; auth interno bajo `/api/v1/internal/auth`. Sesiones separadas por host y audiencia. Endpoints ilustrativos; el contrato exhaustivo es siguiente entregable.

| Método y ruta relativa | Propósito |
|---|---|
| POST public/registration-challenges, POST .../verify | Verificar contacto para registro; rate limit |
| POST public/uploads | Ingreso de adjunto con sesión de registro temporal |
| POST public/complaints | Alta idempotente, devuelve número y recepción |
| POST public/tracking-challenges, POST .../verify | OTP para consulta; respuesta genérica al iniciar |
| GET public/complaints/{publicNumber} | Proyección autorizada, historial público y respuesta |
| GET public/attachments/{id}/download | Descargar archivo autorizado y limpio |
| POST public/complaints/{publicNumber}/information-responses | P1, responder solicitud habilitada |
| GET internal/complaints, GET internal/complaints/{id} | Bandeja y detalle filtrados por autorización |
| POST internal/complaints/{id}/review | Iniciar revisión |
| POST internal/complaints/{id}/classifications | Clasificar con motivo y versión esperada |
| POST internal/complaints/{id}/assignments | Derivar/reasignar |
| POST internal/assignments/{id}/accept o /reject | Resolver derivación |
| POST internal/assignments/{id}/reports | Informe interno |
| POST internal/complaints/{id}/response-versions | Crear borrador versionado |
| POST internal/response-versions/{id}/approvals | Aprobar/rechazar versión |
| POST internal/response-versions/{id}/publish | Publicación con precondiciones |
| POST internal/complaints/{id}/close o /reject | Cierre/rechazo explícito y motivado |
| POST internal/alerts/{id}/acknowledge | Confirmar recepción operativa de alerta |
| GET internal/attachments/{id}/download | Descarga autorizada y auditada |
| GET internal/dashboard, GET internal/audit-events | P1, indicadores y auditoría |
| POST internal/exports, GET internal/exports/{id} | P1, exportación asincrónica y descarga autorizada |

DTOs cerrados, tamaños máximos, validación de campos y enums en servidor, SQL parametrizado, errores en `application/problem+json` sin datos sensibles ni stack traces. 400 solicitud inválida, 401 no autenticado, 403 denegación (404 uniforme donde se oculte existencia), 409 conflicto de versión/transición, 413 tamaño, 429 límite de frecuencia. `Idempotency-Key` ligado a actor/sesión y operación, hash de payload, respuesta persistida en la misma transacción; reutilización con payload diferente produce conflicto. Reintentos de operaciones inciertas solo con misma clave. CSRF en comandos con cookie, Origin comprobado. No cachear endpoints autenticados o descargas (`Cache-Control: no-store`); CSP, HSTS, cabeceras de seguridad y CORS deshabilitado salvo necesidad explícita. No exponer OpenAPI interno sin autenticación.

## 8. Seguridad y privacidad por diseño

### 8.1 Identidad interna

OIDC Authorization Code + PKCE, `state` y `nonce`, redirect URIs exactas, validar firma, emisor, audiencia y expiración mediante librería probada. Identidad estable `issuer + sub`; vincular a usuario interno aprovisionado, no autoasignar permisos por email. MFA requerido en IdP y política de acceso verificable. La API actúa como BFF para flujo de identidad, guarda tokens solo del lado servidor si son necesarios y emite identificador de sesión opaco de alta entropía. Cookie `__Host-` con Secure, HttpOnly, SameSite=Lax (evaluar callbacks), Path=/ y sin Domain. Cookies con nombres distintos para portal/backoffice. Rotar sesión tras login y cambios relevantes, invalidar al desactivar usuario/rol, logout local y federado cuando aplique. Idle 15–30 min y máximo 8 h como propuesta; step-up MFA para exportaciones/cambios sensibles según política. No usar JWT persistidos en localStorage.

### 8.2 Acceso externo sin cuenta

```mermaid
sequenceDiagram
  participant U as Usuario
  participant A as API pública
  participant D as PostgreSQL
  participant W as Worker
  U->>A: Solicitar consulta con número y contacto
  A->>D: Verificar elegibilidad y crear desafío si procede
  A-->>U: Respuesta genérica
  W->>D: Procesar aviso OTP autorizado
  W-->>U: Código por email
  U->>A: Presentar desafío y código
  A->>D: Validar HMAC, expiración e intentos atómicamente
  A->>D: Consumir desafío y crear sesión limitada
  A-->>U: Cookie opaca
  U->>A: Consultar reclamo
  A->>D: Aplicar permiso y proyección pública
  A-->>U: Datos autorizados únicamente
```

Propuesta OTP de 6 dígitos aleatorios, 10 min de vigencia, 5 intentos por desafío; cooldown de 60 s, límites acumulados por destino/caso/IP y registro de abuso. Invalidar anteriores al reenviar. HMAC con secreto fuera de BD y challenge ID; comparación segura; envío mediante payload efímero cifrado en job, nunca logs; purgar al enviar/expirar. No devolver existencia del caso ni del email en errores, evitar diferencias observables de tiempos, aplicar medidas de abuso sin bloquear sistemáticamente a usuarios legítimos. Sesión de registro temporal separada de seguimiento; 15 min idle, 30 min máximo como valores iniciales. El OTP demuestra control de un buzón, no identidad legal ni representación del paciente. Para contenido clínico o de terceros, exigir validación institucional de representación y autorización explícita por campo/documento. Permitir recepción del reclamo sin revelar información de paciente; si la verificación previa resulta inaccesible, definir canal asistido institucional. El número de seguimiento por sí solo nunca autoriza.

### 8.3 Autorización contextual (RBAC + ABAC)

Evaluar `actor + acción + recurso + sede/área + sensibilidad + representación + estado`. Denegar por defecto, aplicar en queries/listados, DTOs de salida, exportaciones, descargas y jobs. No confiar en permisos del frontend. Guards globales para autenticación/capacidad, servicio de políticas de dominio para autorización de objeto; filtrar antes de paginar o agregar, no traer todo y filtrar después. Revalidar derechos en operaciones críticas y revocar sesiones tras cambios de permisos. Las cuentas de servicio tienen permisos específicos, no simulan administradores.

| Acción | Externo | Operador | Área | Supervisor/calidad | Admin | Auditor |
|---|---|---|---|---|---|---|
| Registro/consulta | Propio autorizado | Casos autorizados | Asignados | Ámbito autorizado | No por defecto | Lectura autorizada |
| Clasificar/derivar | No | Sí | No, puede devolver | Sí | No | No |
| Informe interno | No | Según permiso | Asignados | Sí | No | Lectura autorizada |
| Publicar respuesta | No | Sí, con precondiciones | No | Según permiso | No | No |
| Aprobar sensible | No | No | Solo capacidad especializada explícita si política permite | Sí, según especialidad y segregación | No | No |
| Cerrar | No | Simples | No | Críticos autorizados | No | No |
| Usuarios/catálogos | No | No | No | Según permiso de configuración | Sí | Lectura autorizada |
| Auditoría/exportar | Historial público | Ámbito y permiso | Ámbito y permiso | Ámbito y permiso | Solo configuración autorizada | Ámbito autorizado |

Para casos legales, privacidad y clínicos, el permiso de aprobación especializada es independiente del rol genérico; autor no se autoaprueba cuando se exige separación. Si una persona no posee la capacidad necesaria, el flujo queda bloqueado y escala. Revisar matriz con responsables reales antes de producción. Las proyecciones externas se construyen con allowlist explícita (no serializar entidades y quitar campos a posteriori). No mostrar notas internas, indicadores de riesgo internos, datos de terceros ni metadatos sensibles.

### 8.4 Adjuntos

```mermaid
stateDiagram-v2
  [*] --> QUARANTINED: ingreso válido
  QUARANTINED --> SCANNING: worker reclama
  SCANNING --> CLEAN: análisis satisfactorio y promoción
  SCANNING --> REJECTED: malicioso o no permitido
  SCANNING --> QUARANTINED: fallo temporal / reintento
  SCANNING --> SCAN_FAILED: reintentos agotados
  SCAN_FAILED --> QUARANTINED: revisión autorizada
```

MVP: API recibe multipart por streaming (sin buffer completo), límites preliminares 10 MB por archivo, 5 por caso/alta, cuota agregada y timeouts; PDF/JPEG/PNG exclusivamente como propuesta. Comprobar extensión, tipo detectado por firma y estructura; rechazar archivos cifrados/indeterminados que no puedan analizarse. Nombre original saneado, clave aleatoria, SHA-256 e identificador interno. Bucket cuarentena inaccesible para descarga general. Worker aislado con permisos mínimos, límites CPU/memoria y sin tráfico externo salvo lo necesario; firmas antivirus actualizadas. Copiar a bucket limpio con integridad comprobada, actualizar BD solo después; reintentos idempotentes y limpieza de huérfanos. Si el scanner falla, no habilitar acceso. No confiar únicamente en antivirus; no renderizar HTML/SVG activo; servir como `attachment`, `nosniff`, tipo permitido. La API autoriza y audita cada descarga y transmite el archivo; URL firmada de vida corta sería evolución si throughput lo exige (no equivale a auditar descarga efectiva). Acreditación de representación es adjunto restringido. Purga de cargas abandonadas sujeta a política; no borrar evidencia asociada accidentalmente. No enviar archivos a servicios públicos de análisis.

### 8.5 Protección transversal

TLS, cifrado en reposo de BD/buckets/backups con KMS, rotación y segregación de claves; valorar cifrado de campos según amenaza y necesidad de búsqueda. Secretos en secret manager, no repositorio ni logs; credenciales de corta duración donde sea viable. CSP restrictiva, sanitización/escape de textos, evitar HTML enriquecido libre, protección CSRF, SQLi, XSS, IDOR/BOLA, SSRF y rate limiting. Evitar scripts de terceros/analytics con datos de paciente. No persistir información sensible en caches de browser o service workers. Minimización y retención por clase de dato. Notificación genérica sin diagnóstico, descripción, DNI ni adjuntos; para críticos, destinatarios autorizados y canal/fallback aprobado. En entornos no productivos solo datos sintéticos. Backups, logs y exportaciones tienen la misma clasificación de seguridad que sus datos de origen.

Auditoría de negocio separada del log técnico: actor, rol/contexto, fecha, acción, caso/entidad, resultado, motivo, campos modificados de allowlist, correlación; no volcar contenido clínico ni secretos. Cambios de negocio y auditoría en misma transacción; accesos relevantes registrados antes de devolver contenido; fallos de auditoría de accesos sensibles bloquean entrega. Registrar apertura de detalle, descarga, exportación, aprobación, cambio de rol, accesos denegados relevantes y alertas. Almacén append-only para runtime, exportación periódica a destino protegido e integridad verificable como defensa adicional. Acceso a auditoría auditado. Procedimiento de acceso excepcional/break-glass solo si política institucional explícita; no implementar bypass genérico.

## 9. Procesamiento asincrónico, SLA y confiabilidad

### 9.1 Outbox y jobs

Guardar evento de dominio y auditoría en la misma transacción que el cambio. Un despachador interno crea jobs en PostgreSQL en transacción, con clave única por evento/tipo/destinatario. Workers reclaman lotes pequeños con `FOR UPDATE SKIP LOCKED`, marcan lease, liberan transacción y procesan fuera de ella. Campos mínimos: `job_id`, `event_id`, `kind`, `status`, `available_at`, `lease_until`, `attempts`, `dedup_key`, `last_error_code`. Recuperar leases vencidos y controlar heartbeat; finalización condicionada al token de lease. Reintentos con backoff+jitter; límite por tipo, estado fallido permanente y reejecución autorizada/auditada. Priorizar alertas críticas con concurrencia reservada y workers separados de escaneo pesado si necesario. No almacenar PII en payload salvo secreto OTP cifrado temporalmente; referenciar identificadores.

Garantía de procesamiento: al menos una vez, handlers idempotentes. Email externo puede duplicarse si falla tras aceptación y antes de persistir; usar idempotencia del proveedor cuando exista y reconciliar resultados sin prometer exactly-once. Distinguir queued/sent/provider accepted/delivered/bounced; confirmación humana de alerta es otro concepto. Un fallo permanente debe crear alerta visible y activar canal alternativo acordado. Worker caído: API conserva casos y outbox, muestra degradación, monitoreo externo activa intervención; recepción crítica debe indicar que portal no reemplaza atención inmediata.

### 9.2 SLA

Dos relojes: primera respuesta humana sustantiva y resolución. Acuse automático no cuenta. Baja 3/10 días hábiles; media 2/7; alta 24 horas hábiles/5 días hábiles; crítica alerta inmediata y objetivo provisional 4 horas corridas más seguimiento diario, según cobertura. No afirmar SLA clínico ni plazos legales. Política versionada, calendario laboral, feriados, zona horaria y hora de corte aprobados. Crear objetivos desde recepción, con `due_at`, `met_at`, `breached_at`, política aplicada y versión. Cambios de prioridad recalculan desde recepción conforme a política propuesta sin borrar incumplimientos previos; derivación no reinicia relojes. Sin pausas automáticas. Para críticos, seguimiento diario es objetivo recurrente, no inventar fecha de resolución definitiva. Guardar fecha de cierre y publicación por separado.

Job periódico cada minuto (provisional) consulta objetivos exigibles por índice y crea alertas deduplicadas por objetivo/versión/tipo, sin depender de timers en memoria. Dashboard calcula vencimiento actual por fecha de objetivo aun si worker está caído. Alerta crítica se encola en la transacción de recepción, no espera scanner periódico. Ack humano con responsable, fecha y escalamiento si no se confirma en plazo institucional; notificar a supervisor y responsable conforme a política. Pruebas de feriados, horario de corte, límites exactos, cambios de prioridad, reintento y reinicio de worker. Los tiempos de SLA son reglas de negocio; no son SLO de infraestructura.

## 10. UX, observabilidad y métricas

Portal mobile-first: inicio, registro, confirmación, seguimiento OTP, detalle público y P1 respuesta a solicitud. Backoffice: login, bandeja, detalle con tabs, clasificación, derivación, informe, borrador/aprobación/publicación, cierre, alertas, P1 dashboard/catálogos/auditoría/exportación. Estados explícitos de carga, vacío, error, escaneo pendiente y conflicto 409. No cachear contenido sensible al salir ni hacer optimismo en aprobación/cierre. Objetivo WCAG 2.2 AA, pruebas manuales de teclado/lector y contraste; no afirmar conformidad sin evaluación. Exportaciones con columnas allowlist, evitar CSV formula injection, archivo privado de expiración controlada y autorización al generar y descargar. Indicadores según alcance y definiciones de la especificación funcional §10; consultas agregadas inicialmente sobre PostgreSQL, no data warehouse.

Métricas técnicas: tasa/latencia de requests (ruta normalizada, sin identificadores), errores, pool de conexiones, CPU/memoria, antigüedad del job más viejo, outbox pendiente, reintentos/fallos, scanner/firmas, retraso del scheduler, alerta crítica sin ack, rebotes, backup age y pruebas de restauración. Logs JSON Pino con `trace_id` y `request_id` sin body/headers sensibles; redactar URL/número público y tokens, no introducir PHI en traces. `/health/live` vida de proceso y `/health/ready` dependencias necesarias, solo información mínima y restringidos. Alertas de infraestructura por canal independiente del propio email de aplicación. SLO provisionales: 99.9% mensual de recepción/consulta (aprox. 43 min de indisponibilidad en mes de 30 días), p95 API de lectura <500 ms y escritura <1 s sin cargas/servicios externos, p95 creación de intento de aviso crítico <60 s desde commit con dependencias sanas. Medir capacidad con pruebas; no confundir intento con entrega ni ack humano.

## 11. Infraestructura y recuperación

```mermaid
flowchart TD
  DNS[DNS institucional] --> EDGE[Balanceador TLS/WAF]
  EDGE --> WEB[Hosting de SPAs sin caché de datos sensibles]
  EDGE --> A1[API réplica 1]
  EDGE --> A2[API réplica 2]
  A1 --> DB[(PostgreSQL gestionado / privado)]
  A2 --> DB
  W[Worker supervisado] --> DB
  A1 --> OB[(Objetos privados)]
  A2 --> OB
  W --> OB
  W --> SC[Scanner]
  DB --> BK[Backups cifrados / PITR]
  OB --> BK
  SEC[Secret manager / KMS] --> A1
  SEC --> A2
  SEC --> W
  A1 --> OBS[Monitoreo restringido]
  A2 --> OBS
  W --> OBS
```

Referencia de producción en cloud o plataforma institucional equivalente, sujeto a residencia de datos y evaluación de proveedores. Aislar edge, red privada de app, datos/objetos, identidad, administración y monitoreo. Egress allowlist cuando sea viable. No abrir DB/worker/scanner a Internet. TLS y certificados gestionados; DNS separados, cabeceras y rate limit en edge/API. Servicios con cuentas diferentes. Administración por acceso seguro y MFA, no SSH público por defecto. Contenedores no-root, FS read-only salvo temporales controlados, límites de recursos, imágenes mínimas, escaneo de dependencias y SBOM. Gestión central de secretos y rotación. No usar Docker Compose como única estrategia de HA productiva; es para local o laboratorio.

| Ambiente | Componentes | Datos |
|---|---|---|
| Local | Compose, API/worker/SPAs, PostgreSQL, S3 simulado, capturador SMTP, IdP dev y scanner | Sintéticos |
| CI | Contenedores efímeros y fixtures | Sintéticos |
| Staging | Topología equivalente, menor capacidad, secretos propios | Sintéticos; nunca copia directa de producción |
| Producción | 2 réplicas API, worker supervisado con reinicio automático y redundancia según cobertura, BD gestionada con HA/PITR, objetos privados, IdP y email aprobados | Reales solo tras gate institucional |

Sizing inicial para evaluar, no presupuesto: API 1–2 vCPU/1–2 GiB por réplica; worker 1–2 vCPU/1–2 GiB aparte del scanner (dimensionar memoria por motor y archivos); PostgreSQL 2 vCPU/4–8 GiB y almacenamiento autoexpandible con alertas. Pool dimensionado con `replicas × conexiones + worker + operaciones < max_connections`, reserva administrativa. Escalar por p95/CPU y atraso de trabajos; revisar capacidad de scanner y tamaño de objetos. Si el servicio crítico exige continuidad aun con pérdida de zona, redundancia de worker, edge, IdP y DB conforme al objetivo. Sin proveedor/volumen no se estima costo.

Propuesta RPO <=15 min y RTO <=4 h para desastre, sujetos a aprobación y pruebas. PITR con WAL, snapshots cifrados, versiones/backup de objetos y configuración/IdP; retención temporal propuesta de backups 30 días pendiente de política. Restauración coherente BD-objetos: objetos versionados y referencias verificables, inventario y reconciliación de faltantes/huérfanos. Restaurar en red aislada, validar permisos, integridad, sesiones revocadas y claves; mantener worker/email desactivados hasta reconciliar jobs para evitar reenvío. Simulacro antes de producción y periódicamente (trimestral propuesto), medición de RPO/RTO real. El procedimiento institucional de contingencia para alertas críticas debe ser independiente de la recuperación técnica.

## 12. CI/CD y estrategia de pruebas

```mermaid
flowchart LR
  PR[Pull request] --> CI[Lint, types, unit, integración, contratos]
  CI --> SEC[SCA, SAST, secretos, SBOM, imagen]
  SEC --> ART[Build inmutable firmado]
  ART --> ST[Staging + migración y E2E]
  ST --> G{Aprobación y gates}
  G -->|Sí| PROD[Migración controlada y despliegue rolling]
  PROD --> SM[Smoke tests y monitoreo]
  SM -->|Regresión| RB[Rollback app o roll-forward BD]
```

Protección de rama, review obligatorio y CODEOWNERS para seguridad/migraciones. PR ejecuta typecheck, lint, tests, generación/validación de OpenAPI, pruebas de migración sobre PostgreSQL real, detección de secretos, SCA y SAST. Construir una vez, promover mismo digest, escanear imagen y generar SBOM; OIDC de CI hacia infraestructura si soportado. Sin secretos de producción en PR ni credenciales permanentes en repositorio. Staging verifica E2E, accesibilidad, scanner, roles y alertas. Migrator separado y `prisma migrate deploy` en release controlado; no `db push` en producción. Expand-contract para cambios de esquema, backfills controlados y releases compatibles N/N-1; rollback de aplicación solo si esquema compatible, migración destructiva requiere plan de restauración o roll-forward. Gate manual de producción y smoke con datos sintéticos claramente marcados y notificaciones externas deshabilitadas o controladas. Plan de rollback y backups verificados.

| Nivel | Casos mínimos |
|---|---|
| Unitario | Transiciones, clasificación, reglas SLA, política contextual, versiones de aprobación |
| Integración | FK/unique, idempotencia, CAS/transacciones, outbox, leases, autorización por consulta, redacción DTO |
| Concurrencia | Doble cierre, doble derivación, aprobación versus edición, OTP simultáneo, dos workers |
| E2E | Registro→seguimiento→clasificación→derivación→informe→aprobación→respuesta→cierre, notificaciones fallidas |
| Seguridad | Matriz negativa de permisos, BOLA, CSRF, XSS, inyección, abuso OTP, descarga de otro caso, adjunto rechazado/no analizado, exportación |
| Resiliencia | Reinicios API/worker, caída proveedor/BD/scanner, jobs duplicados, recuperación de backups |
| Accesibilidad | Navegación teclado, foco, lector, contraste, responsive y errores claros |
| Rendimiento | Carga representativa, p95, backlog, carga de adjuntos, límites y pool |

Usar OWASP ASVS como checklist de verificación (objetivo nivel 2, adaptar a riesgos, sin afirmar certificación). Gate P0: ningún bypass de autorización conocido, todos los recorridos críticos y pruebas negativas aprobados; hallazgos críticos/altos sin resolver bloquean producción salvo tratamiento formal que no deje riesgos esenciales abiertos. Validación institucional de riesgos, accesos y procedimientos. Cobertura de branches críticos y reglas de negocio priorizada sobre un porcentaje global arbitrario.

## 13. Plan de implementación y trazabilidad

| Etapa | Entrega técnica | Criterio de salida |
|---|---|---|
| 1 Fundaciones | Monorepo, CI, Docker local, OIDC/sesiones, autorización, BD, catálogos seed, auditoría, bandeja/detalle | Pruebas negativas de acceso y migraciones; datos sintéticos |
| 2 Recepción | Portal, verificación, carga/escaneo, alta idempotente, proyección y confirmación | Recepción y seguimiento aislados, adjuntos privados, trazabilidad |
| 3 Gestión | Clasificación, asignación, SLA, alertas, informe, versiones/aprobación, respuesta y cierre | Ciclo P0 completo; concurrencia y fallos externos probados |
| 4 Operación | Solicitud de info, dashboard, administración, consulta de auditoría, exportación, hardening, recuperación | E2E, accesibilidad, pruebas de carga y restore, aceptación institucional |

IDs funcionales y reglas se mapean en §5. Cada ticket técnico debe enlazar EXT/INT/RB correspondiente y criterios de prueba. No se prometen duraciones sin tamaño del equipo, capacidad y estimación. No integrar P2 antes de estabilizar núcleo.

## 14. Registro de decisiones (ADR)

| ADR | Decisión propuesta | Cuándo reconsiderar |
|---|---|---|
| 001 | Monolito modular y BD única | Equipos o necesidades de aislamiento/escalado demostradas |
| 002 | SPA externas/internas separadas, mismo backend | Cambio de UX/SEO o aislamiento requerido |
| 003 | OIDC para personal, OTP limitado para externo | Política de identidad y representación más fuerte |
| 004 | PostgreSQL + Prisma + SQL revisado | Evidencia de límites de ORM/BD, no por moda |
| 005 | Outbox y jobs en PostgreSQL sin Redis | Backlog/latencia/contención medidos; preservar outbox al migrar |
| 006 | Archivos privados con cuarentena y descargas vía API | Throughput exige URLs firmadas con riesgo evaluado |
| 007 | Autorización contextual servidor y proyecciones separadas | Nuevos tenants o políticas complejas |
| 008 | Concurrencia por versión y transacciones; auditoría append-only | Necesidad regulatoria/forense adicional |
| 009 | SLA como objetivos relacionados, sin pausa automática | Política institucional aprobada de calendarios/pausas |
| 010 | Infra gestionada preferente, sin Kubernetes obligatorio | Plataforma corporativa o requisitos de soberanía/HA |

## 15. Bloqueantes y validaciones pendientes

Antes de producción: definir si es una institución o SaaS, volumen real, IdP y MFA existentes, hosting/residencia/transferencias y proveedores, contratos de tratamiento, base jurídica/retención y eliminación legítima, representación y alcance público, cobertura y responsables de alertas críticas/fallback/ack, calendario y reglas SLA, criterios de aprobación especializada y cierre, RPO/RTO/SLO acordados, límites de adjuntos, accesibilidad, prueba de restauración y evaluación de seguridad. Si no existe cobertura 24/7, no prometerla y diseñar canal de contingencia. Ninguna de estas decisiones se considera aprobada por la clínica.

Los documentos de origen contienen propuestas normativas y funcionales, no una certificación. Esta arquitectura no valida cumplimiento legal, no determina proveedor ni costos, y no constituye implementación probada. La próxima etapa es ERD físico y migraciones, seguida de contrato OpenAPI completo, wireframes, backlog técnico y código.

## 16. Referencias técnicas consultadas

- Base funcional: `especificacion_funcional_mvp_v1.md` (especialmente §§2–9, 11–13), derivada de los dos archivos de texto aportados.
- NestJS, [Modules](https://docs.nestjs.com/modules), [Guards](https://docs.nestjs.com/guards), [Queues](https://docs.nestjs.com/techniques/queues).
- PostgreSQL, [SELECT / locking clauses](https://www.postgresql.org/docs/current/sql-select.html) — uso de SKIP LOCKED limitado a consumidores de cola.
- OWASP, [Authorization](https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html), [Session Management](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html), [OAuth2](https://cheatsheetseries.owasp.org/cheatsheets/OAuth2_Cheat_Sheet.html), [File Upload](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html), [ASVS index](https://cheatsheetseries.owasp.org/IndexASVS).

Estas referencias sustentan patrones técnicos; los valores de dimensionamiento, expiración, estructura de módulos y despliegue son decisiones propuestas para este proyecto.

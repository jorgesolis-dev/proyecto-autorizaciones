# Nexo Salud — Diseño UX/UI MVP 1.0

Estado: propuesta de diseño para validación, prototipo HTML navegable local. Marca, textos, paleta, tamaños y nombres ficticios son decisiones de diseño propuestas, no identidad institucional aprobada. No se implementa ni despliega la aplicación React/NestJS. No introducir información real.

## 1. Fuentes y alcance

Se inspeccionaron `especificacion_funcional_mvp_v1.md` (pantallas EXT-01 a EXT-08, INT-01 a INT-15, estados y RB), `arquitectura_tecnica_mvp_v1.md` (dos SPA, BFF, paquetes, seguridad), `modelo_datos_mvp/README.md` (invariantes, SLA, revisión especializada), `api_rest_mvp/endpoints.md`, `README.md` y `openapi.yaml` (DTOs y rutas). En caso de diferencia el contrato API más reciente determina los nombres de los campos y operaciones; los ajustes pendientes de persistencia del contrato no se dan por implementados. Se excluyen reapertura, cuenta permanente, encuestas e integraciones P2. P1 se habilita por feature flag y permisos; seguridad P0 no se difiere.

## 2. Abrir el prototipo

Descargar `prototipo.html` y abrirlo en un navegador moderno (si el visor de archivos no ejecuta JavaScript, descargar y abrir localmente). No requiere instalar dependencias, conexión a internet ni iniciar un servidor. Si la política corporativa bloquea `file://`, servirlo desde un servidor HTTP local autorizado, p. ej. `python -m http.server 8080` en el directorio y abrir `http://localhost:8080/prototipo.html`. Los datos existen solo en memoria; recargar restablece los ocho casos iniciales. El código OTP de demostración es 123456 y el correo es `demo@example.invalid`. El número público de ejemplo es `ABCDEFGH234567AB`.

Escenario A: Portal > Registrar > solicitar código > 123456 > datos ficticios > hecho, riesgo No y descripción de 30 caracteres > revisión y aceptación > enviar. Guardar número; consultar con OTP. Backoffice > Operador / Persona A > bandeja > abrir número > iniciar revisión > clasificación > derivar a Admisión, Sede Central. Cambiar perfil a Responsable de área > aceptar > informe. Volver a Operador > Respuesta > nueva versión > publicar > Cierre > propuesta > confirmar. Volver a portal > consultar número y ver respuesta y cierre.

Escenario B: Supervisor / Calidad, Persona A > caso `CDEFGH234567ABCD` > Respuesta > guardar nueva versión. No se permite autoaprobar. Cambiar a Persona B, mismo rol, para simular revisiones CALIDAD y CLINICA, una por especialidad. Publicar cuando ambas se registraron. Guardar propuesta de cierre y cambiar de identidad para aprobarla por separado. Los grants de especialidad se simulan; no representan permisos reales. Un operador no ve casos sensibles en este escenario. Administrador edita catálogo de áreas sin ver reclamos; Auditor tiene vista de lectura; responsable de área ve solo Admisión de Sede Central. Estos perfiles fijos son ejemplos, no motor ABAC completo.

Escenario C: consultar `DEFGH234567ABCDE` con OTP y enviar información solicitada; verificar cambio en bandeja. El prototipo no envía correos, no almacena archivos ni ejecuta antivirus, no verifica representación, no implementa sesiones reales, concurrencia, reloj SLA, API ni base de datos. El CSV y comprobante son archivos locales ficticios. No utiliza localStorage. Las secciones no interactivas y variantes pendientes están en la matriz de pantallas.

## 3. Principios y navegación

Portal mobile-first, una acción dominante, voseo argentino simple y lenguaje no clínico. Aviso de urgencias visible en inicio y registro; no presentar tiempos de respuesta como atención de emergencia. Ayuda y privacidad accesibles desde inicio. No exigir cuenta permanente. Flujo por pasos: contacto verificado → reclamante/representación → hecho/evidencia → revisión/envío → comprobante → consulta OTP → detalle, solicitudes P1.

Backoffice desktop-first para actividad intensiva, con navegación adaptable. Sidebar: Dashboard (P1), Bandeja (P0), Alertas (P0), Auditoría (P1 según permiso), Exportaciones (P1 según permiso), Administración (P1). Para P0 sin dashboard, redirigir al listado. Detalle: Resumen, Clasificación, Derivación, Comunicaciones, Adjuntos, Respuesta, Cierre, Historial. Las acciones disponibles dependen de `allowedActions` y de las proyecciones del backend; nunca inferir acceso a partir de ocultar botones. Mostrar motivo del bloqueo cuando no revele información restringida. Mantener filtros en URL sin PII, no persistir contenido del caso ni credenciales en navegador. Usar ruta separada por host para externo/interno en producción; selector de perfiles solo demo.

```mermaid
flowchart TD
  H[Inicio portal] --> O[OTP registro]
  O --> D[Datos reclamante]
  D --> E[Hecho y adjuntos]
  E --> R[Revisión y envío]
  R --> C[Comprobante]
  H --> T[Consulta número y email]
  C --> T
  T --> V[OTP seguimiento]
  V --> P[Detalle público]
  P --> I[Información adicional P1]
  I --> P
  H --> A[Ayuda y privacidad]
```

```mermaid
flowchart TD
  L[Login OIDC MFA] --> B[Bandeja]
  B --> D[Detalle]
  D --> C[Clasificación]
  D --> A[Derivación e informe]
  D --> M[Comunicaciones y adjuntos]
  D --> R[Respuesta versionada]
  R --> V[Aprobaciones requeridas]
  V --> P[Publicar]
  P --> S[Propuesta cierre]
  S --> X[Aprobaciones cierre]
  X --> F[Cerrar]
  L --> K[Dashboard / Alertas]
  L --> G[Administración / Auditoría / Exportaciones según permisos]
```

## 4. Sistema visual y componentes

Tokens en `tokens.json`; CSS de referencia incorporado en HTML. Fondo #F4F7F8, primario #0F766E, oscuro #12343B, texto #172D35, secundario #526773; información azul, advertencia ocre, error rojo y confirmación verde. Inter si está instalada, fallback system-ui, no dependencia de fuentes remotas. Espaciado 4/8/12/16/24/32/48; radios 8/12/16, controles objetivo 44 px; foco 3 px azul, outline offset 4. Tamaños tipográficos 13/14/16/20/24/32. Diseño institucional sin logos ni identidad real. Tokens semánticos, no usar colores directos en componentes de producción.

| Componente React propuesto | Props / composición | Conducta y variantes |
|---|---|---|
| Button | variant, size, busy, disabled | primaria/secundaria/destructiva; evitar doble submit, texto de carga, foco visible |
| FormField | label, description, error, required | label asociado, aria-invalid, aria-describedby, no placeholder como etiqueta |
| Select / RadioGroup | value, options, error | teclado nativo, seleccionar sin enviar automáticamente |
| Checkbox | checked, label | consentimiento no premarcado; enlace de aviso |
| Stepper | currentStep, steps | aria-current=step; pasos previos conservan estado efímero |
| StatusBadge | status, label | texto explícito; color secundario; mapeo público/interno separado |
| SlaIndicator | kind, dueAt, breachedAt | dos objetivos/seguimiento, fecha local, vencido separado de estado |
| AlertBanner | severity, message, action | urgente/aviso/éxito; role alert solo para mensajes que requieren atención inmediata |
| AttachmentPicker | policy, uploads | máximo 5/10 MiB, PDF/JPEG/PNG; cuarentena, limpio, rechazado, error, cancelar/reintentar |
| Timeline | items | lista cronológica con fecha, acción, actor solo si interno y autorizado |
| DataTable | columns, rows, sort, cursor | header semántico, filtros, vacíos, paginación, foco en fila/enlace, scroll local móvil |
| KPI / BarChart | label, count, data | números y tabla alternativa, no depender de gráfica |
| Dialog / Confirm | heading, body, onConfirm | foco inicial y retorno, Escape, no cerrar inadvertidamente, confirmar publicación/cierre |
| ApprovalPanel | scopes, decisions, revision | autor distinto, especialidades pendientes, invalidación por cambio material |
| RedactedSection | reason | sección omitida o explicación segura, no mostrar datos ocultos en DOM |
| AsyncState | loading, error, empty, ready | skeleton aria-busy, reintento, mensajes sin PII, región de estado |
| VersionConflict | reload, safeDraft | 409: refrescar y comparar sin reintentar escritura; conservar borrador solo en memoria |
| SessionExpired | restart | 401: limpiar caché y PII; reiniciar verificación; evitar continuar sin autorización |

## 5. Estados, interacciones y contratos

- NUEVO → EN_REVISION → DERIVADO → EN_GESTION → RESPONDIDO → CERRADO; PENDIENTE_INFORMACION retorna al estado activo previo; RECHAZADO requiere motivo y política. Aprobación, vencido, escalado y clasificación vigente son atributos, no estados principales. Público: RECIBIDO, EN_REVISION, EN_GESTION, ESPERANDO_RESPUESTA, RESPUESTA_ENVIADA, CERRADO, NO_ADMITIDO; no filtrar estados internos al usuario.
- Alta: GET catalogs, POST registration-challenges, verify, uploads si aplica, POST complaints con idempotencia. Formulario revisa datos antes de envío, muestra número de 16 caracteres tras 201; una sola alta por sesión. Archivos deben pasar validación de servidor. Campo afectado obligatorio si relación distinta de PACIENTE. El contrato exige `privacyNoticeVersion`, `privacyAccepted`, identificadores de adjuntos, datos del hecho y reclamante. La UI traduce texto humano a UUID y enums; no enviar los nombres del prototipo como DTO.
- Seguimiento: desafío y verificación OTP separados. 202 genérico, 404 uniforme, no revelar existencia; copiar/pegar OTP permitido, reenvío 60 s y aviso de expiración, límites del servidor. No mostrar información de terceros hasta acreditar representación. No usar número público como secreto.
- Bandeja: cursor y filtros autorizados por servidor; estado, prioridad, categoría, sede, área, SLA; no PII directa ni búsqueda por DNI/email hasta habilitar diseño protegido. Mostrar orden descendente por fecha de recepción y UUID. Indicadores consistentes con filtros autorizados.
- Comando interno: leer `summary.version` y `reviewRevision`, enviar `X-Expected-Version`, `Idempotency-Key`, `X-CSRF-Token` según contrato. No actualizar estado de forma optimista en operaciones sensibles; esperar respuesta confirmada. 409: alertar, preservar borrador efímero, refrescar, revalidar y pedir confirmación. 412 configuración: refrescar ETag. 422: explicar aprobación faltante sin divulgar datos. 429: mostrar reintento según Retry-After; 503: estado no confirmado y reintento con misma clave. 401: reautenticación; 403/404: no divulgar información. Mapear `Problem.code` y `correlationId` a lenguaje simple.
- Aprobaciones: mostrar versión exacta y `reviewRevision`, scopes CALIDAD/CLINICA/LEGAL/PRIVACIDAD/RRHH aplicables, decisiones por alcance; una nueva versión o revisión material invalida aprobaciones. Revisores con grant explícito, diferente autor. Cierre tiene propuesta y aprobaciones independientes. Cierre excepcional exige motivo y validación institucional. No automatizar cierre por silencio.
- Sesión: cookie HttpOnly, BFF OIDC/MFA o OTP; frontend no recibe tokens IdP. No cachear contenido sensible en disco, ni registrar textos/PII en analytics. Al salir o cambiar sesión limpiar QueryClient, formularios, recursos y archivos en memoria. Auditoría de lectura/descarga/exportación se registra en backend.
- SLA: usar `slaObjectives`, no inventar fechas ni computar calendario local. Mostrar primera respuesta humana, resolución o seguimiento; diferenciar alerta inmediata de plazo de respuesta. Vencido no implica cierre. No pausar por espera salvo cambio formal de política.

## 6. Responsive y accesibilidad

Objetivo WCAG 2.2 AA, sin afirmar certificación. Referencias: https://www.w3.org/TR/WCAG22/ y https://www.w3.org/WAI/WCAG22/quickref/. Portal 320–767 px: columna única, controles a ancho completo cuando conviene, stepper legible, sin scroll horizontal de página; >=768: 2 columnas en datos vinculados; formulario max 760 px. Backoffice: >=1024 sidebar + espacio de trabajo; 768–1023 navegación compacta; <768 menú adaptable, KPIs 2 columnas, tabla en región desplazable con nombre accesible, detalle apilado. En producción considerar vista de tarjetas equivalente para bandeja móvil. No fijar elementos que oculten foco. La demo usa navegación horizontal adaptable bajo 850 y grids apilados bajo 560.

Criterios: contraste texto normal >=4.5:1 y grande >=3:1, componentes relevantes >=3:1; foco visible/no oculto; navegación por teclado sin trampas; enlace saltar al contenido; headings y landmarks; error de campo textual y resumen con enlaces; zoom 200%, reflow 320 CSS px; objetivos táctiles 44 px (WCAG 2.5.8 mínimo 24 CSS px con excepciones); etiquetas y autocomplete adecuados; autenticación permite pegar OTP, sin rompecabezas; alertas accesibles con aria-live, no anunciar cada tecla; lectores de pantalla NVDA/VoiceOver; confirmar acciones irreversibles; no animaciones necesarias; gráfico con etiquetas/números y alternativa textual. Probar colores, foco, zoom, contraste real y lector de pantalla antes de declarar cumplimiento.

## 7. Integración con repositorio

```
apps/portal/src/{routes,features/{registration,tracking,help},app}
apps/backoffice/src/{routes,features/{queue,detail,classification,assignments,communications,approvals,closure,alerts,admin,reporting},app}
packages/ui/src/{tokens,primitives,forms,patterns,layouts}
packages/api-client/      # cliente generado de OpenAPI 3.1
packages/contracts/       # DTOs/validadores, no importar Prisma al frontend
```

React+Vite, Tailwind y componentes accesibles shadcn/ui como prevé arquitectura; React Hook Form + Zod para validación UX (servidor autoritativo), TanStack Query para datos y mutaciones; React Router para navegación (decisión propuesta). Cliente `credentials: include` same-origin, CSRF, Correlation ID, cancelación, error normalizado. No habilitar cache persistente. Roles y capacidades del GET auth/session; navegación filtrada y acciones específicas de ComplaintDetail.allowedActions. Usar proyecciones públicas separadas. Cada mutation invalida únicamente consultas autorizadas afectadas; no prefetch de objetos restringidos.

## 8. Prioridad y aceptación

P0: identidad, registro y seguimiento, bandeja, detalle, clasificación, derivación e informe, respuesta, aprobación, cierre, adjuntos, alertas, auditoría generada y permisos. P1: información adicional, dashboard, administración, lectura auditoría/exportación. P2 fuera. Ver `pantallas_api.md` para mapa completo con diseño, CTA y alcance prototipo. `VALIDACION.md` documenta pruebas ejecutadas y faltantes. Próximos pasos: validar con operadores/pacientes representativos, acordar marca y textos legales y canales reales, resolver migraciones API pendientes, implementar UI React con contratos reales, tests de accesibilidad y seguridad, e2e con API y BD. No se asume que los objetivos de SLA, scopes o calendarios propuestos estén aprobados.

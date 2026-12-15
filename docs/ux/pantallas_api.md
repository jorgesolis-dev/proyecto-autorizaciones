# Catálogo de pantallas y trazabilidad API

Prefijo común `/api/v1`. Se usa `{id}` como abreviación de identificadores de recurso del YAML; los nombres y esquemas exactos están en `openapi.yaml`. «Demo» significa interacción local, no llamada API. «Diseño» significa especificado, no implementado en HTML.

| ID / prioridad | Pantalla / ruta React propuesta | Diseño y acción principal | API principal | Prototipo |
|---|---|---|---|---|
| EXT-01 P0 | `/`, `/ayuda` | Inicio, aviso urgencia, registrar/consultar; FAQ y privacidad | GET public/catalogs | Demo |
| EXT-02 P0 | `/registrar` | 4 pasos: OTP, reclamante, hecho/evidencia, revisión; validación y consentimiento; campos paciente condicionales | POST public/registration-challenges[/verify], POST public/uploads, GET public/uploads/{id}, POST public/complaints | Demo, evidencia solo nombres, sin prueba de representación |
| EXT-03 P0 | `/confirmacion` | Número, fecha, comprobante, consulta; no exponer PII | POST public/complaints → ComplaintReceipt | Demo comprobante TXT |
| EXT-04 P0 | `/consultar` | Número+email, OTP y mensajes genéricos; expiración y reenvío | POST public/tracking-challenges[/verify], GET public/tracking-session | Demo sin expiración real |
| EXT-05 P0 | `/seguimiento/:number` | Estado público, timeline, demora, respuesta; adjuntos autorizados | GET public/complaints/{number}, GET public/attachments/{id}/download | Demo, no descarga de evidencia |
| EXT-06 P1 | `/seguimiento/:number` | Solicitud activa, fecha límite, texto y adjuntos; enviar con confirmación | POST public/complaints/{number}/uploads, GET .../uploads/{id}, POST .../information-responses | Demo texto; adjuntos y fecha pendientes |
| INT-01 P0 | `/login` | Acceso institucional, sesiones expiradas, MFA delegado, ayuda | GET internal/auth/login, callback, session; POST logout | Selector demo |
| INT-02 P0 | `/reclamos` | Tabla, filtros número/estado/prioridad/categoría/área/sede/SLA, orden, cursor, sin PII | GET internal/complaints | Demo número, estado, prioridad, SLA; filtros restantes y cursor diseño |
| INT-03 P0 | `/reclamos/:id` | Encabezado estado, prioridad, SLA, versión; pestañas, datos limitados por autorización; iniciar revisión | GET internal/complaints/{id}, POST .../review | Demo |
| INT-04 P0 | `/reclamos/:id/clasificacion` | Historial, categoría, prioridad, sensibilidad, motivo, banderas de riesgo, SLA vigente | GET/POST .../classifications, GET/POST .../risks, POST internal/risks/{id}/clear | Demo clasificación; riesgo explícito/clear diseño |
| INT-05 P0 | `/reclamos/:id/derivaciones` | Área de sede, responsable/cola, motivo, fecha; aceptar/rechazar; historial | GET/POST .../assignments, POST internal/assignments/{id}/accept o reject | Demo área, vencimiento, aceptar/rechazar; responsable e historial detallado diseño |
| INT-06 P0 | misma | Informe interno, devolver operador con motivo, notas | GET .../reports, POST internal/assignments/{id}/reports y return | Demo informe; devolución diseño |
| INT-07 P0 | `/reclamos/:id/respuesta` | Editor texto plano, vista previa externa, versiones, checklist, publicar | GET/POST .../response-versions, POST internal/response-versions/{id}/publish | Demo nueva versión, publicación; historial completo diseño |
| INT-08 P0 | pestañas respuesta/cierre | Revisión por especialidad, autor, versión, revisión de riesgo, decisión y motivo rechazo | GET/POST internal/response-versions/{id}/approvals y internal/closure-proposals/{id}/approvals | Demo dos identidades y scopes CALIDAD/CLINICA/PRIVACIDAD; grants y resto diseño |
| INT-09 P0 | `/reclamos/:id/cierre` | Tipo, causa, resolución, acción, propuesta, aprobar si aplica, confirmación; rechazo admisión con motivo/vínculo | GET/POST .../closure-proposals, POST .../close, POST .../reject | Demo cierre ordinario; excepciones y rechazo admisión diseño |
| INT-10 P0 | `/alertas` | Alertas críticas y vencidas; confirmar lectura humana; abrir detalle, no confundir ack con resolución | GET internal/alerts, POST internal/alerts/{id}/acknowledge, GET .../sla-objectives | Demo |
| INT-11 P1 | `/dashboard` | Abiertos, nuevos, vencidos, críticos, por estado/prioridad/categoría/área, filtros y drill-down | GET internal/dashboard, GET internal/complaints | Demo KPIs y estado/prioridad; restantes diseño |
| INT-12 P1 | `/admin/{catalogo}` | Catálogos, edición, ETag, desactivar, permisos y confirmación | `/internal/admin/*` (30 operaciones) | Demo alta/desactivación de áreas; resto diseño |
| INT-13 P1 | `/auditoria` y pestaña historial | Fecha, acción, actor, correlación, ámbito y acceso; filtro y cursor; sin texto clínico | GET internal/audit-events | Demo eventos simulados |
| INT-14 P1 | `/exportaciones` | Seleccionar filtros, solicitar job, estado, vencimiento y descarga; revalidar permiso | POST internal/exports, GET internal/exports/{id}[/download] | Demo CSV local; job y expiración diseño |
| Transversal P0 | `/reclamos/:id/adjuntos` | Carga, cuarentena, error, limpio, descarga, permisos sensibles, justificación y revocación | GET/POST .../attachments, GET internal/attachments/{id}/download, GET/POST .../grants, POST internal/attachment-grants/{id}/revoke | Demo nombres; grants y descarga diseño |
| Transversal P0 | `/reclamos/:id/representacion` | Pendiente, concedida, rechazada, revocada; alcance, fecha, evidencia, decisión explícita | GET .../representations, POST internal/representations/{id}/decisions | Diseño; demo oculta respuesta por representación pendiente |
| Transversal P0/P1 | `/reclamos/:id/comunicaciones` | Notas internas separadas; mensajes/avisos externos; solicitud P1, respuesta y cancelación | GET/POST .../notes, GET .../messages, POST .../notices, GET/POST .../information-requests, POST internal/information-requests/{id}/cancel | Demo notas y solicitud texto; avisos/cancelación diseño |

## Diseño de administración (subpantallas P1)

Todas: título y descripción, tabla con identificador/nombre/activo, búsqueda y cursor; botón Nuevo, formulario con datos del DTO exacto y confirmación, errores por campo; editar según ETag, desactivar con motivo donde aplica; no borrar con historial. Sin acceso implícito a casos. Vistas específicas:

| Recurso | Contenido/formulario | Endpoint |
|---|---|---|
| Sedes | Código, nombre, activo | `/internal/admin/sites` |
| Servicios | Sede, código, nombre, activo | `/internal/admin/services` |
| Áreas | Sede, código, nombre, activo | `/internal/admin/areas` |
| Categorías | Código, nombre, prioridad/sensibilidad base, activo | `/internal/admin/categories` |
| Usuarios | Issuer/subject, datos operativos, activo, acceso; no contraseña IdP | `/internal/admin/users` |
| Acceso de usuario | Roles, sedes, áreas, grants especializados; revisar antes de guardar; cambios revocan sesiones | `/internal/admin/users/{id}/access` |
| Roles y permisos | Matriz de capacidades, rol seleccionado, confirmación de cambios; no escalamiento | `/internal/admin/roles`, `/permissions`, `/roles/{id}/permissions` bajo admin |
| Calendarios | Zona horaria, ventanas por día, feriados; crear revisión, validar superposición | `/internal/admin/business-calendars` |
| Políticas SLA | Prioridad, tipo, unidad, duración, calendario; nueva versión, validar conflicto | `/internal/admin/sla-policies` |

## Variantes de pantalla transversales

Carga: skeleton y aria-busy, conservar estructura. Vacío: explicación y acción válida (quitar filtro o iniciar caso). Error recuperable: aviso y reintento. Permiso: 403 genérico; objeto no visible 404 uniforme. Sesión expirada: reautenticar y limpiar estado. Conflicto versión: refrescar y revisar cambios antes de nueva escritura. Acción irreversible: resumen del objeto y texto exacto a publicar/cerrar, confirmación explícita. Envío incierto: consultar resultado/reintentar misma clave idempotente, no generar otro reclamo. Archivos pendientes: indicar cuarentena y bloquear descarga. Alta riesgo: aviso inmediato de urgencias y confirmación sin prometer respuesta clínica. Representación: no renderizar datos/adjuntos restringidos. Aprobación pendiente: explicar especialidad faltante solo a roles habilitados. Indicadores: indicar periodo, sede, alcance y fecha de corte, no presentar datos ficticios como reales.

Fuera del MVP: EXT-07/08 e INT-15 (P2 reapertura/encuesta). Cuenta permanente, WhatsApp, HIS y workflows CAPA avanzados no tienen rutas activas.

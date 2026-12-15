# Sistema de gestión de quejas y reclamos sanitarios

**Especificación funcional consolidada — versión 1.0 (borrador para validación)**  
**Fecha:** 14 de diciembre de 2026  
**Alcance:** MVP de portal externo y backoffice interno.

## 1. Propósito y alcance

Centralizar la recepción, clasificación, derivación, investigación, respuesta y cierre de reclamos de pacientes, familiares y representantes, con seguimiento externo, control de tiempos y trazabilidad interna. El sistema no reemplaza la atención de urgencias ni la historia clínica.

P0: requisito imprescindible para habilitar el MVP. P1: funcionalidad de la primera versión que puede desarrollarse tras el núcleo P0. P2: evolución posterior. Los controles necesarios para operar con seguridad son P0 aun si alguna pantalla de administración correspondiente es P1.

| Módulo | Primera versión | Diferido |
|---|---|---|
| Portal | Registro, confirmación, consulta, respuesta institucional, adjuntos | Cuenta permanente, encuesta y reapertura autoservicio |
| Backoffice | Bandeja, detalle, clasificación, asignación, derivación, informe, respuesta, cierre | Aprobaciones multinivel, acciones correctivas CAPA completas |
| Identidad | Verificación del contacto externo y acceso interno autenticado | Integración de identidad con HIS u otros sistemas |
| SLA | Primera respuesta, resolución objetivo, alertas por prioridad | Reglas complejas por sede, categoría y área |
| Comunicación | Portal y notificaciones por email | WhatsApp, SMS y omnicanalidad |
| Gestión | Indicadores operativos, catálogos, usuarios, exportación simple | Analítica avanzada, predicción y plantillas configurables |
| Seguridad | Autorización contextual, auditoría, protección de adjuntos | Automatización avanzada de políticas; no se difieren controles esenciales |

## 2. Actores y permisos

| Rol | Capacidades | Alcance de acceso |
|---|---|---|
| Externo (paciente, familiar, representante) | Registrar, consultar, adjuntar, leer respuesta y contestar solicitudes habilitadas | Reclamo propio o representación acreditada; solo proyección externa |
| Operador | Revisar, clasificar, asignar, derivar, solicitar datos, redactar, enviar y cerrar casos simples | Casos autorizados de su bandeja o equipo |
| Responsable de área | Aceptar derivación, investigar, añadir informe interno, devolver o solicitar datos a través del operador | Casos asignados a su área y evidencia necesaria |
| Supervisor / Calidad | Reasignar, escalar, aprobar, validar cierres críticos, controlar SLA e indicadores | Ámbito institucional autorizado, con restricciones por sensibilidad |
| Administrador | Configurar usuarios, roles, áreas, sedes, servicios, categorías y SLA | Configuración; sin acceso automático al contenido sensible |
| Auditor | Consultar trazabilidad y reportes autorizados | Solo lectura; alcance explícito y exportación controlada |

Se propone combinar Supervisor y Calidad en el MVP. Las revisiones legales, clínicas y de privacidad deben asignarse a personas autorizadas por la institución, aunque no exista aún un rol de aplicación separado para cada especialidad. La aprobación de un caso legal exige intervención legal autorizada, no solamente aprobación de un supervisor genérico. Registrar identidad, fecha y decisión del aprobador. Un familiar puede iniciar un reclamo, pero no adquiere automáticamente derecho a consultar datos clínicos del paciente.

## 3. Pantallas y requisitos funcionales

### 3.1 Portal externo

| ID | Pantalla / capacidad | Prioridad | Resultado verificable |
|---|---|---|---|
| EXT-01 | Inicio y ayuda mínima | P0 | Acceso a registro y consulta, aviso de urgencia, privacidad y canales institucionales |
| EXT-02 | Nuevo reclamo | P0 | Formulario accesible por pasos; valida campos, representación, riesgo y adjuntos |
| EXT-03 | Confirmación | P0 | Identificador único, comprobante y aviso de recepción |
| EXT-04 | Consulta y verificación | P0 | Número y código temporal enviado a contacto verificado; errores genéricos |
| EXT-05 | Detalle y respuesta | P0 | Estado público, última actualización, historial externo y respuesta institucional |
| EXT-06 | Información adicional | P1 | Solicitud con vencimiento, respuesta del usuario y adjuntos |
| EXT-07 | Solicitud de reapertura | P2 | Motivo y evidencia adicional; revisión interna antes de reabrir |
| EXT-08 | Encuesta de cierre | P2 | Una encuesta por cierre habilitado |

Formulario de nuevo reclamo:

| Grupo | Campos |
|---|---|
| Reclamante | Nombre y apellido, documento, email, teléfono y relación con paciente (obligatorios según MVP original) |
| Paciente afectado | Nombre si difiere del reclamante; documento cuando sea necesario para identificarlo; acreditación de representación según acceso requerido |
| Hecho | Sede, servicio, fecha aproximada, categoría sugerida; profesional si se conoce (opcional) |
| Reclamo | Descripción obligatoria; expectativa de resolución opcional |
| Riesgo | Pregunta obligatoria sobre riesgo actual para el paciente |
| Evidencia | PDF e imágenes permitidas, opcionales; límites de tamaño/cantidad configurables y verificación de seguridad |
| Privacidad | Aviso de tratamiento, constancia de aceptación y versión del aviso |

Validaciones: impedir envío incompleto; permitir fecha aproximada; sugerencia de mínimo de 30 caracteres para descripción a validar con usuarios; no revelar existencia de pacientes. Si hay riesgo actual, mostrar indicación de contactar a guardia/emergencias y activar alerta crítica sin presentar el portal como atención inmediata. La aceptación del aviso de privacidad no sustituye la evaluación de la base jurídica aplicable.

### 3.2 Backoffice interno

| ID | Capacidad | Prioridad | Resultado verificable |
|---|---|---|---|
| INT-01 | Login y sesión | P0 | MFA interno, expiración, bloqueo/rate limit, acceso auditado |
| INT-02 | Bandeja | P0 | Buscar por número y datos autorizados; filtrar estado, prioridad, categoría, área, sede y SLA |
| INT-03 | Detalle | P0 | Resumen, texto original, clasificación, derivaciones, mensajes, adjuntos, resolución, historial |
| INT-04 | Clasificación | P0 | Categoría, prioridad, sensibilidad, área, responsable y SLA; motivo para cambios críticos |
| INT-05 | Derivación y asignación | P0 | Área destino, responsable o cola, motivo, vencimiento y aceptación/rechazo de la derivación |
| INT-06 | Gestión del área | P0 | Informe interno y devolución al operador; no publica automáticamente contenido externo |
| INT-07 | Respuesta | P0 | Borrador, validación, aprobación cuando aplica, publicación de versión y registro de envío |
| INT-08 | Aprobación sensible | P0 | Impide publicar/cerrar sin aprobación requerida; rechazo motivado y nueva revisión si cambia texto |
| INT-09 | Cierre | P0 | Resolución, tipo de cierre, causa o indicación justificada de no determinada, responsable y fecha |
| INT-10 | Escalamiento y alertas | P0 | Casos críticos y vencidos visibles y notificados a responsables autorizados |
| INT-11 | Dashboard | P1 | Indicadores agregados, filtros y acceso a casos autorizados |
| INT-12 | Catálogos y usuarios | P1 | CRUD lógico; configuración inicial segura disponible P0; desactivación sin borrar históricos |
| INT-13 | Consulta de auditoría | P1 | Lectura filtrada de eventos; generación de eventos P0 |
| INT-14 | Exportación simple | P1 | Exportación autorizada, minimizada y auditada |
| INT-15 | Reapertura interna y externa | P2 | Motivo, nuevo ciclo de SLA y preservación del cierre anterior |

## 4. Flujo y estados

Flujo normal: Nuevo → En revisión → Derivado → En gestión → Respondido → Cerrado. La clasificación y la propuesta de respuesta ocurren dentro de las etapas correspondientes. La aprobación simple se modela como condición de publicación, no como estado principal del reclamo.

| Estado interno | Estado público | Transiciones permitidas propuestas |
|---|---|---|
| Nuevo | Recibido | En revisión |
| En revisión | En revisión | Derivado, Pendiente de información (P1), Rechazado |
| Derivado | En gestión | En gestión, En revisión (rechazo o reasignación motivados) |
| En gestión | En gestión | Respondido, Pendiente de información (P1), En revisión (reasignación) |
| Pendiente de información (P1) | Esperando tu respuesta | Estado activo previo, o cierre justificado conforme a política |
| Respondido | Respuesta enviada | Cerrado |
| Cerrado | Cerrado | Reabierto (P2) |
| Rechazado | No admitido / No corresponde | Revisión excepcional autorizada, conforme a política |
| Reabierto (P2) | Reabierto | En revisión |

Propuesta de simplificación: clasificación completada, aprobación pendiente, escalado y vencido se manejan como atributos o estados de entidades relacionadas, no como estados principales. El borrador de formulario no es un reclamo enviado. Vencido puede coexistir con En gestión y no impide avanzar. Cada transición valida autorización, estado previo y precondiciones en servidor; toda transición se audita. Para MVP no se implementa cierre automático por silencio hasta aprobar una política institucional.

## 5. Categorías, prioridad y sensibilidad

| Categoría | Área sugerida | Prioridad base |
|---|---|---|
| Atención médica | Dirección médica / servicio | Alta |
| Guardia | Guardia / dirección médica | Alta |
| Turnos | Admisión | Baja |
| Demoras | Operaciones / servicio | Media |
| Facturación | Administración | Media |
| Obras sociales / prepagas | Convenios | Media |
| Trato del personal | Atención al paciente / RRHH | Media |
| Internación | Internación / enfermería | Alta |
| Laboratorio / estudios | Diagnóstico | Media |
| Higiene e infraestructura | Mantenimiento | Baja |
| Medicación | Farmacia / enfermería / dirección médica | Alta |
| Seguridad del paciente | Calidad / dirección médica | Crítica |
| Datos personales / historia clínica | Privacidad / legales / sistemas | Alta |
| Accesibilidad | Atención al paciente / infraestructura | Media |

Valores iniciales propuestos cuando el documento MVP indica un rango: seleccionar una prioridad base y elevar según circunstancias. Prioridad, sensibilidad y categoría son dimensiones distintas: la presencia de datos de salud exige protección, no convierte automáticamente cualquier reclamo en una emergencia clínica. Sensibilidad: normal, sensible, crítica. Severidad separada y subcategorías avanzadas se difieren. Marcadores de riesgo legal, evento adverso, discriminación/acoso, privacidad y riesgo actual se gestionan desde el MVP aunque no sean categorías independientes.

## 6. SLA y escalamiento

| Prioridad | Primera respuesta | Resolución objetivo |
|---|---|---|
| Baja | 3 días hábiles | 10 días hábiles |
| Media | 2 días hábiles | 7 días hábiles |
| Alta | 24 horas hábiles | 5 días hábiles |
| Crítica | Alerta inmediata; máximo propuesto 4 horas corridas sujeto a cobertura institucional | Seguimiento diario hasta resolución según protocolo |

Los valores son objetivos propuestos, no garantías ni plazos legales verificados. Definir calendario, feriados, turnos, zona horaria, responsable de guardia y cobertura real antes de producción. La discrepancia de fuentes sobre horas hábiles/corridas en casos críticos se resuelve provisionalmente a favor del escalamiento inmediato; no declarar atención 24/7 sin capacidad institucional efectiva.

Reglas propuestas: reloj desde recepción; acuse automático no equivale a primera respuesta humana sustantiva; no pausar automáticamente por pedido de información hasta definir política; conservar historial de fechas objetivo y recalcular con motivo cuando cambia prioridad; registrar vencimiento de primera respuesta y resolución por separado. No extender SLA global mediante una derivación. Para críticos, alertar a Calidad/Dirección médica y responsable designado según naturaleza del caso. Para privacidad y legales, restringir visibilidad y avisar a responsables específicos. Para vencimientos, notificar al responsable y supervisor. Los avisos críticos deben tener confirmación o procedimiento alternativo institucional. No se implementa detección por IA; señales explícitas y reglas simples son suficientes para MVP.

## 7. Reglas de negocio consolidadas

| ID | Regla |
|---|---|
| RB-01 | Cada envío válido genera un número único. |
| RB-02 | Texto original inmutable; los complementos se registran aparte. |
| RB-03 | Cambios de estado, prioridad, asignación y resolución quedan auditados. |
| RB-04 | Derivación exige clasificación mínima, área, responsable o cola responsable, motivo y plazo. |
| RB-05 | Riesgo actual y seguridad del paciente generan escalamiento crítico inmediato. |
| RB-06 | Vencimiento alerta al responsable y supervisor. |
| RB-07 | Respuesta externa publicada se conserva inmutable y versionada. |
| RB-08 | Acceso por rol, área, sensibilidad y representación; denegación por defecto. |
| RB-09 | Casos críticos o sensibles definidos por política (legales, mala praxis, evento adverso, discriminación, privacidad, seguridad del paciente) requieren aprobación antes de publicar y cerrar. |
| RB-10 | Indicadores ejecutivos agregados, sin datos identificatorios por defecto. |
| RB-11 | Usuarios y catálogos históricos se desactivan, no se eliminan operativamente. |
| RB-12 | Reapertura P2 registra motivo, conserva antecedentes y abre ciclo de SLA. |
| RB-13 | Adjuntos privados con clasificación, autorización y trazabilidad de acceso. |
| RB-14 | Cierre exige resolución, causa (o justificación de no determinada), tipo de cierre y respuesta publicada salvo excepción autorizada. |
| RB-15 | Cierre por falta de respuesta requiere política, plazo, constancia de solicitud y motivo. No se automatiza en MVP. |
| RB-16 | Notas internas y mensajes externos tienen visibilidad separada; nunca se copian automáticamente. |
| RB-17 | Rechazo y duplicados requieren motivo; duplicados se vinculan sin destruir evidencia. |
| RB-18 | Una modificación de la respuesta tras aprobación invalida esa aprobación. |
| RB-19 | Cambios concurrentes no deben sobrescribir silenciosamente información. |
| RB-20 | Registro externo sin cuenta no equivale a acceso anónimo a información sensible. |

## 8. Modelo conceptual de información

No es todavía un modelo físico de base de datos. Entidades y relaciones propuestas:

| Entidad | Propósito |
|---|---|
| Reclamo | Identidad, estado, canal, fecha de recepción, clasificación vigente y responsable actual |
| Reclamante | Identificación, contacto y vínculo con paciente |
| Paciente afectado / representación | Identificación mínima y acreditación cuando corresponda |
| Evento | Sede, servicio, fecha aproximada, descripción original y riesgo declarado |
| Clasificación | Categoría, prioridad, sensibilidad, motivo, autor y vigencia |
| Derivación | Área origen/destino, responsable, fechas, aceptación, motivo e informe |
| Mensaje | Canal, dirección, visibilidad, contenido, autor, fecha |
| Adjunto | Metadatos, sensibilidad, propietario, referencia de archivo y estado de análisis |
| Respuesta / aprobación | Borradores, versiones publicadas y decisiones autorizadas |
| Resolución | Causa, acción tomada, tipo de cierre, responsable y fecha |
| SLA | Política aplicada, objetivos, vencimientos y eventos de cumplimiento |
| Auditoría | Actor, acción, entidad, fecha, cambios permitidos y correlación |
| Usuario, rol, área, sede, servicio, categoría | Identidad interna, estructura y catálogos |
| Verificación externa / notificación | Desafío temporal de acceso y registro de comunicaciones |

Un reclamo tiene un reclamante, un evento y un paciente afectado cuando corresponde; puede tener múltiples derivaciones, clasificaciones, adjuntos, mensajes, respuestas y eventos de auditoría. Propuesta: un responsable operativo vigente, con historial de reasignaciones. No replicar una historia clínica ni crear un maestro clínico de pacientes en esta versión.

## 9. Seguridad, privacidad y UX

Requisitos funcionales P0: autorización del lado servidor en cada operación, incluida descarga; MFA interno; verificación externa con código temporal y limitación de intentos; enlaces no predecibles y sesiones con expiración; datos y archivos cifrados en tránsito y almacenamiento; adjuntos privados con cuarentena/escaneo antes de habilitar acceso; no incluir información clínica en correos de aviso; separación de proyección pública e interna; registro de accesos relevantes, descargas, exportaciones y cambios de permisos. Los logs no deben almacenar contraseñas, códigos ni copias innecesarias de datos de salud. Auditoría protegida contra modificación ordinaria. Mantener copias de seguridad y probar restauración antes de operar con información real.

Portal mobile-first, navegación por teclado, etiquetas y mensajes comprensibles, contraste adecuado, estados no dependientes solo del color y objetivo de accesibilidad WCAG 2.2 AA citado en el documento integral. El backoffice prioriza bandeja, filtros, historial y acciones por rol. No se afirma cumplimiento normativo ni de accesibilidad sin evaluación específica. Política de conservación, eliminación legítima, manejo de incidentes, representación y base jurídica del tratamiento pendientes de validación institucional/legal.

## 10. Indicadores operativos

| Indicador | Definición inicial propuesta |
|---|---|
| Abiertos | Casos no terminales al momento de consulta |
| Nuevos | Casos en estado Nuevo |
| Críticos abiertos | Casos abiertos con prioridad crítica vigente |
| Vencidos abiertos | Casos abiertos con al menos un objetivo de SLA exigible incumplido y pendiente |
| Por estado/prioridad/categoría/área | Conteo de casos distintos por dimensión vigente |
| Tiempo de resolución | Media del tiempo desde registro hasta cierre de casos cerrados en el período (declarar unidad y exclusiones) |
| Cumplimiento de primera respuesta/resolución | Porcentaje de casos con objetivo evaluable cumplido, por reloj separado; pendiente de definición final de cohortes |

Distinguir vencimiento actual de incumplimiento histórico. No usar el acuse automático como primera respuesta. Los filtros por período deben indicar si se aplican a fecha de recepción o cierre. Reaperturas y satisfacción se incorporan en P2. Las exportaciones respetan el mismo ámbito de autorización.

## 11. Criterios de aceptación transversales

- Un envío válido genera un identificador único y deja el contenido original inalterable. Un reintento no debe duplicar inadvertidamente el caso.
- Un usuario externo no puede consultar otro reclamo por conocer su número o documento; el desafío de verificación expira y tiene límite de intentos.
- Un responsable de área no puede acceder a casos ajenos ni a adjuntos restringidos por URL directa.
- Sin clasificación mínima no hay derivación; sin aceptación o gestión autorizada no hay avance indebido.
- Un caso de riesgo actual activa prioridad crítica y notificación interna; un fallo del canal de aviso queda registrado para intervención.
- Una respuesta con aprobación obligatoria no puede publicarse ni un caso cerrarse antes de validar los requisitos. Si se edita, requiere nueva aprobación.
- Una nota interna nunca aparece en la consulta externa ni en notificaciones al usuario.
- Un archivo rechazado o sin analizar no se habilita para descarga.
- El caso puede estar en gestión y vencido simultáneamente. Los objetivos y cambios de prioridad se conservan.
- Cierre sin tipo, resolución o requisitos de aprobación es rechazado. Excepciones a respuesta previa exigen autorización y motivo.
- Cada operación relevante genera un evento de auditoría; un auditor no puede alterar casos ni registros.
- Desactivar un usuario o categoría preserva historial. Las métricas y exportaciones no eluden permisos.

## 12. Orden de implementación

| Etapa | Entrega |
|---|---|
| Sprint 1 — Fundaciones | Identidad y permisos, catálogos iniciales, modelo de reclamo, auditoría, bandeja y detalle con datos sintéticos |
| Sprint 2 — Recepción | Portal, formulario, adjuntos seguros, confirmación, verificación y seguimiento |
| Sprint 3 — Gestión | Clasificación, SLA, derivación, informe de área, aprobación, respuesta, cierre y alertas |
| Sprint 4 — Operación | Dashboard, información adicional, pantallas administrativas, consulta de auditoría, exportación y pruebas integrales |

Los sprints son secuencia sugerida, no estimación de duración o compromiso de entrega. Ningún despliegue con datos reales antes de pasar controles P0 y revisión institucional. El backlog original HU-01 a HU-23 se mantiene como referencia; INT-08 (HU-15) y registro de auditoría se elevan a P0; HU-06 se incluye en EXT-05 P0; HU-07 queda P2. Las pantallas de administración pueden completarse en P1 si existe aprovisionamiento inicial seguro P0.

## 13. Registro de decisiones y pendientes

| Tema | Diferencia encontrada | Consolidación propuesta / validación requerida |
|---|---|---|
| SLA | Integral por prioridad/categoría; MVP por prioridad | Solo prioridad en v1; validar calendarios, pausas y plazos |
| Críticos | 4 horas hábiles en MVP; inmediato/máximo 4 horas en integral | Alerta inmediata y objetivo de 4 horas corridas sujeto a cobertura real |
| Aprobación | Alta/crítica en integral, críticos/sensibles en MVP; HU-15 P1 | P0 para críticos y casos sensibles definidos; alta no sensible según política |
| Estados | Vencido, escalado, clasificado y aprobación como estados en integral | Atributos o estados relacionados; vencido nunca sustituye estado principal |
| Reapertura | Incluida en flujo/estados, pero P2 en prioridades MVP | Diferir autoservicio y transición formal P2; ofrecer canal institucional de revisión mientras tanto |
| Identidad externa | Número + email/documento en wireframes; código email en decisión MVP | Número + código temporal; identidad/representación para revelar contenido sensible |
| Datos de contacto | Integral pide email o teléfono; MVP exige ambos | Mantener propuesta del MVP; validar minimización y alternativa accesible |
| Dashboard | P0 en indicadores, pantalla P1 | Alertas y filtros críticos P0, dashboard completo P1 |
| Roles | Calidad y Supervisor separados en integral | Combinados en MVP; revisión especializada por personas autorizadas |
| Cierre | Causa obligatoria en integral, resolución y tipo en MVP | Exigir causa o justificación de no determinada; sin cierre automático por ahora |
| Seguridad | Auditoría básica y adjuntos simples en MVP | Controles de acceso/escaneo/auditoría P0; interfaz y granularidad avanzada después |
| Catálogo | 17 categorías integral, 14 en MVP | 14 categorías y marcadores de riesgo; validar áreas y defaults |

Pendientes bloqueantes para puesta en producción: responsables y cobertura de alertas críticas; reglas de aprobación y representación; política de cierre, conservación y privacidad; calendario de SLA; definición de campos realmente imprescindibles; límites y tipos de adjuntos; validación de accesibilidad y pruebas de seguridad. Pendientes para arquitectura: modalidad de despliegue, proveedor de identidad, email y almacenamiento, volumen esperado, disponibilidad, respaldo y recuperación, esquema de base de datos y contratos API. No se ha elegido stack tecnológico ni se realizó asesoramiento legal o verificación normativa externa.

## 14. Fuentes y trazabilidad

- Documento integral: `Texto pegado(20261214-183452).txt`. Roles y permisos, pantallas y wireframes, flujo y estados, categorías/SLA, privacidad/UX, modelo conceptual y reglas RB-01 a RB-15.
- Documento MVP: `Texto pegado (2)(4).txt`. Alcance (líneas 30–71), roles y pantallas (75–124), flujo y datos (128–220), categorías y SLA (225–272), indicadores/auditoría (276–326), sprints e historias (330–424), aceptación y decisiones (554–710).
- Los IDs EXT/INT, controles técnicos adicionales, definiciones de KPI, reglas de transición simplificadas y resoluciones de contradicciones se introducen en esta consolidación como propuestas explícitas para validación, no como requisitos institucionales ya aprobados.

# AGENTS.md — Nexo Salud

## 1. Identidad y fuente de verdad

- Proyecto: Nexo Salud — sistema de gestión de quejas y reclamos sanitarios.
- Repositorio oficial: https://github.com/jorgesolis-dev/proyecto-autorizaciones
- Rama principal: `main`.
- Fuente de verdad: el contenido y el historial remoto de GitHub. Los ZIP son entregables complementarios, no sustitutos del repositorio.
- Alcance de este archivo: toda la raíz y sus subdirectorios. Leerlo antes de iniciar cualquier incremento, corrección o tarea de documentación.

## 2. Reglas obligatorias de trabajo

1. Consultar el repositorio remoto y su último commit antes de cada implementación; leer este archivo, README, backlog, ADR, contratos y migraciones aplicables.
2. Trabajar sobre la última versión disponible de `main`. Si se recibe un ZIP, compararlo con el árbol remoto; resolver discrepancias sin perder cambios existentes.
3. Preservar las funcionalidades existentes, las migraciones históricas y los cambios de otros colaboradores. No sobrescribir ni borrar archivos sin una razón justificada.
4. Publicar TODO el trabajo del incremento en GitHub: código fuente, documentación, migraciones, pruebas, configuración, contratos, scripts, evidencias sanitizadas y backlog. No dejar cambios únicamente en el chat, un entorno temporal o un ZIP.
5. Crear un commit descriptivo por incremento, identificando sprint, alcance y versión cuando corresponda.
6. Verificar el commit remoto y la integridad de los archivos publicados: consultar nuevamente la referencia de `main`, el commit y su árbol; comparar rutas, modos y huellas de los archivos esperados, incluyendo eliminaciones autorizadas.
7. No declarar terminado un sprint sin informar el resultado real de la sincronización y el estado de sus criterios de aceptación.
8. Diferenciar código implementado, pruebas efectivamente ejecutadas, pruebas fallidas y pruebas pendientes. No inventar resultados, commits, archivos ni evidencias.
9. Actualizar README, versión, backlog y documentación técnica en cada incremento de implementación; mantener alineados contrato OpenAPI, DTOs, cliente, esquema Prisma y migraciones.
10. No publicar credenciales, secretos, tokens, archivos de entorno reales ni datos personales o sanitarios reales. Usar exclusivamente datos sintéticos y plantillas de configuración.
11. Entregar adicionalmente un ZIP completo de cada versión, con los archivos versionables del mismo incremento verificado, incluyendo este archivo. Comprobar su integridad y documentar cualquier exclusión.
12. Si falla la sincronización, informar explícitamente los archivos pendientes, el error, la última referencia remota comprobada y qué falta para completar la publicación. No afirmar que se sincronizó si no se verificó.

## 3. Arquitectura y cambios técnicos

- Mantener el monorepositorio pnpm Workspaces + Turborepo, portal y backoffice React/TypeScript, API y worker NestJS, PostgreSQL y Prisma.
- Respetar los límites del monolito modular, el dominio, los casos de uso y los adaptadores. No acoplar la UI directamente a entidades de persistencia.
- Implementar según el backlog, la especificación funcional, la arquitectura, el modelo de datos, los contratos REST y el diseño UX/UI vigentes. Documentar decisiones nuevas y desviaciones en ADR.
- Conservar compatibilidad de contratos y funcionalidades ya entregadas. Revisar cambios de dependencias, versiones y lockfile; no generar lockfiles ficticios.
- No editar migraciones históricas publicadas. Incorporar nuevas migraciones aditivas y verificar tanto una instalación limpia como la actualización desde la versión anterior. Para cambios incompatibles, usar una estrategia expandir/migrar/contraer y un plan de recuperación.
- Mantener consistentes las transacciones, restricciones de integridad, idempotencia y concurrencia optimista del agregado reclamo.
- Mantener Transactional Outbox y jobs persistentes con deduplicación, leases, fencing y reintentos acotados. No prometer entrega exactamente una vez para efectos externos cuando no exista esa garantía.

## 4. Seguridad y privacidad

- Aplicar mínimo privilegio, denegación por defecto, RBAC + ABAC en el servidor y autorización por sede, área, sensibilidad, representación y acción. Filtrar antes de paginar, agregar o exportar. La UI no es un control de seguridad.
- Conservar autenticación interna OIDC + MFA, validación de tokens, sesiones opacas revocables, protección CSRF y separación de sesiones internas y externas.
- Para OTP externo, mantener expiración, límites de intentos y solicitudes, protección criptográfica y respuestas que eviten enumeración. Verificar contacto no acredita representación ni acceso clínico.
- Mantener adjuntos privados en cuarentena hasta verificar su limpieza; aplicar controles de tipo, tamaño, integridad y autorización de descarga. Fallar de forma cerrada ante errores de escaneo o autorización.
- Preservar auditoría de accesos y acciones relevantes, protección append-only y trazabilidad de decisiones. No registrar secretos, OTP, tokens ni contenido sanitario innecesario.
- Validar DTOs, usar consultas parametrizadas y proyecciones explícitas; no exponer entidades Prisma, stack traces ni información interna innecesaria.
- Revisar diferencias y artefactos antes de publicar. El repositorio es público al momento de redactar estas reglas: verificar su visibilidad y no subir archivos `.env` reales, llaves, credenciales, dumps, adjuntos de pacientes ni logs con información sensible.
- Mantener las restricciones local/test mientras no exista autorización institucional y validación integral. No habilitar producción ni datos sanitarios reales por iniciativa del agente.
- Respetar aprobación especializada, segregación de funciones, políticas SLA, cobertura de alertas críticas, retención, privacidad y recuperación acordadas. Las decisiones institucionales pendientes no se consideran aprobadas por escribir código.

## 5. Validación y Definition of Done

Antes de cerrar un incremento, según su alcance:

- Verificar criterios de aceptación y dependencias; ejecutar lint, typecheck, build y pruebas unitarias.
- Ejecutar validación de OpenAPI y Prisma, generación de clientes, migraciones y seed sintético contra PostgreSQL real.
- Ejecutar pruebas de integración y E2E pertinentes, incluyendo casos negativos de autorización, aislamiento, concurrencia, idempotencia, expiración, recuperación y fallos de servicios.
- Revisar accesibilidad (objetivo WCAG 2.2 AA), responsive, estados de error y protección de datos en UI cuando corresponda.
- Comprobar CI/CD, dependencias, secretos y observabilidad. Registrar comandos, entorno, resultados, evidencias y limitaciones.
- Si faltan Docker, PostgreSQL, pnpm, acceso a npm, servicios externos u otros requisitos, documentar el bloqueo y los comandos reproducibles. Una prueba simulada o una transpilación sintáctica no equivale a una integración o compilación integral.
- No marcar tickets como Done si faltan criterios de aceptación, pruebas obligatorias, revisión o aprobación institucional aplicable. Una sincronización exitosa no equivale a una release validada.

## 6. Procedimiento de publicación

1. Leer la referencia remota actual y registrar el SHA base.
2. Implementar y revisar el incremento, actualizando la documentación y el backlog.
3. Ejecutar las pruebas disponibles y registrar los resultados reales.
4. Revisar los archivos versionables y excluir secretos, datos reales, dependencias instaladas y artefactos temporales.
5. Crear el commit con un mensaje descriptivo (por ejemplo, `feat: Sprint 4 - alta y seguimiento (v0.4.0)`).
6. Publicar en `main` respetando las protecciones de rama. Usar una actualización no forzada; si se exige PR, respetar el proceso de revisión. Si cambia la cabeza remota, revisar y reconciliar antes de reintentar. No usar force push ni reescribir el historial.
7. Volver a consultar GitHub y verificar que el commit y los archivos esperados están publicados en `main`. Comparar el árbol completo con el manifiesto local; confirmar que no se perdieron archivos ni se alteraron migraciones previas.
8. Generar y verificar el ZIP completo de la versión publicada; excluir metadatos Git y material sensible. Si el ZIP y GitHub difieren, indicarlo y resolverlo o declarar el bloqueo.

No sustituir una carga completa por un README, un manifiesto o un enlace a un ZIP. Si las herramientas no permiten transferir todo el contenido, conservar el trabajo, publicar únicamente lo que pueda verificarse sin riesgo y declarar la sincronización parcial.

## 7. Informe obligatorio al usuario

Toda entrega de implementación debe informar:

- Sprint, versión, alcance y tickets afectados.
- Repositorio, rama, SHA base, SHA del commit publicado y enlace verificable.
- Resultado de la sincronización, cantidad de archivos esperados/publicados/verificados y lista de pendientes si existen.
- Funcionalidades implementadas y decisiones técnicas adicionales.
- Pruebas ejecutadas con resultados; pruebas no ejecutadas o fallidas y motivos.
- Migraciones, documentación y backlog actualizados.
- ZIP completo descargable de la versión y estado de su verificación.
- Bloqueos, riesgos, autorizaciones pendientes y siguiente paso.

GitHub es la fuente de verdad. No confundir código generado, código publicado, pruebas aprobadas ni autorización para producción.

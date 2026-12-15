# Sprint 8 — Gate P0 / v0.8.0

| Ticket | Incremento | Estado |
|---|---|---|
| Q01 | Corrección de tipos de paginación, matriz de política y pruebas negativas/concurrencia HTTP; BD limpia/upgrade | In Progress: CI integral pendiente |
| Q02 | Build MinIO desde fuentes fijadas; restauración sintética de PostgreSQL y objetos; evidencia CI | In Progress: construcción, restore, escaneo, PITR y hardening pendientes |
| Q03 | Reflow/controles nativos y nuevos tests axe/teclado | In Progress: navegador real, UAT y revisión manual pendientes |

Sin P1. Gate cerrado: no existe evidencia completa de 59 operaciones P0, E2E normal/crítico, seguridad, recuperación, accesibilidad o aprobación institucional. Resolver todos los fallos de CI; verificar lockfile, imágenes y licencias. Simular pérdida y recuperación coordinada de BD, objetos, claves y Keycloak; medir RPO/RTO y contrastar con objetivos institucionales. No utilizar información real.

## v0.8.1 — estabilización

Q01–Q03 permanecen In Progress. Resolver Babel y verificar el lock candidato; ejecutar calidad, BD limpia/upgrade, ACL y restore de almacenamiento, E2E y accesibilidad. La ejecución S08 falló antes de cualquiera de esos controles. No iniciar P1.

## v0.8.2

Q01–Q03: In Progress. CI v0.8.1 aprobó compilación y suites BD, pero auditoría y almacenamiento fallaron; E2E omitido. Nueva resolución y auditoría, Gitleaks, ACL, restore de objetos, E2E y UAT pendientes. P1 bloqueado.

## v0.8.3

- Q01 In Progress: build, suites SQL, worker y ClamAV aprobados en CI v0.8.2. E2E no iniciado por runner incompatible; validar ubuntu-24.04, repetir pruebas normal/crítico, aislamiento y concurrencia HTTP.
- Q02 In Progress: lock auténtico v0.8.2 promovido; Gitleaks, ACL y restore sintético BD/objetos aprobados en el CI anterior. Audit 0 altas/críticas, 37 moderadas y 5 bajas: evaluar umbral explícitamente sin mutear hallazgos; triage residual, imágenes, backups coordinados, PITR, RPO/RTO y aceptación pendientes.
- Q03 In Progress: pruebas de navegador/axe todavía no ejecutadas; UAT, accesibilidad manual y simulacro de alerta crítica pendientes.

Gate P0 cerrado; Sprint 9/P1 bloqueado. Sin datos reales.

## v0.8.4

- Q01 In Progress: CI v0.8.3 calidad, SQL e idempotencia concurrente aprobados; integración de esa versión todavía en ejecución. No declarar cobertura E2E normal/crítica ni RBAC + ABAC HTTP completa.
- Q02 In Progress: lock idéntico, Gitleaks y umbral high/critical aprobados; 42 advisories residuales inventariados y pendientes de remediación/aceptación. Restore BD y ACL/restore de objetos aprobados en v0.8.3; ampliar cobertura de tablas y permisos en v0.8.4, pendiente de ejecución. Recuperación coordinada, PITR, SBOM, imágenes, RPO/RTO y revisión institucional pendientes.
- Q03 In Progress: E2E/axe en espera de resultado; accesibilidad manual, UAT y cobertura crítica pendientes.

Gate P0 cerrado. P1 y producción bloqueados.

## v0.8.5

- Q01 In Progress: reparar algoritmo TOTP y permiso de existencia de paciente; verificar suite SQL bajo rol API y las 14 E2E, sin reducir aserciones.
- Q02 In Progress: restore de 49 tablas y ACL aprobado en v0.8.4 clean/upgrade; repetir en nueva versión. Prioridad inmediata: candidato aislado Nest/file-type/ip-address (8 avisos); storage (5 avisos) exige compatibilidad con SDK y nuevo lock. 42 avisos no aceptados, recuperación coordinada e imágenes pendientes.
- Q03 In Progress: 3 controles axe/reflow anónimos aprobaron en v0.8.3; falta accesibilidad autenticada/manual y UAT normal/crítico.

P0 cerrado; P1 bloqueado. No datos reales.

## v0.8.6

- Q01 In Progress: SQL nexo_api y restauración aprobados en v0.8.5; E2E pendiente en la consulta. Repetir CI con lock candidato promovido.
- Q02 In Progress: 8 avisos runtime API eliminados en auditoría del candidato; 34 restantes (5 storage, 29 tooling/migración); evaluar compatibilidad storage, imágenes y recuperación coordinada.
- Q03 In Progress: falta E2E definitivo, accesibilidad autenticada y manual, UAT y aceptación institucional.

P0 cerrado; P1 y producción bloqueados.

## v0.8.7

- Q01 In Progress: 13/14 E2E en ambos CI v0.8.5/v0.8.6; alta concurrente, tercero y permisos SQL aprobados. Identidad falla tras TOTP. Agregar scope basic sin reducir ACR 2; diagnóstico sanitizado y reautenticación; confirmar por CI.
- Q02 In Progress: auditoría v0.8.6 34 avisos, 0 altos/críticos; 5 storage prioritarios. Candidato aislado con overrides acotados, gate de audit y compatibilidad real, lock vigente intacto. Recuperación sintética BD/objetos aprobada; faltan recuperación coordinada, imágenes, aceptación residual e institucional.
- Q03 In Progress: tres controles axe/reflow anónimos aprobados; completar identidad, accesibilidad autenticada y manual, UAT y aceptación.

P0 cerrado; sin P1, sin producción.

## v0.8.8

- Q01 In Progress: CI v0.8.7 13/14; login inicial aprobado dentro del escenario, fallo de revisión concurrente 200/500 por serialización. Retry acotado y regresión PostgreSQL real preparados; logout y reautenticación no alcanzados. Confirmar CI completo.
- Q02 In Progress: candidato storage rechazado por advisory nuevo 1242820; no promover lock. Reintentar versión 3.7.0 en candidato aislado, con auditoría y compatibilidad real. 34 avisos vigentes, restauración sintética aprobada; recuperación coordinada e imágenes pendientes.
- Q03 In Progress: 3 controles axe/reflow anónimos aprobados; accesibilidad autenticada/manual y UAT pendientes.

P0 cerrado; P1 y producción bloqueados.

## v0.8.9

- Q01 In Progress: CI v0.8.8 6/6 jobs y 14/14 E2E, incluidas concurrencia HTTP/PostgreSQL, revocación y reautenticación TOTP. Falta cobertura integral de flujos especializados y aceptación; repetir gates tras cambios.
- Q02 In Progress: API candidato no cambia lock; storage candidato audit 29 sin nuevos avisos pero API exited (1), compatibilidad no probada. Lock vigente 34 avisos (0 high/critical). Alternativa S3 aislada con import smoke, audit, E2E, ACL, ClamAV, restore y logs de fallo; no promover sin todos los gates. Pendientes imágenes, remediación/aceptación residual, recuperación coordinada, PITR y RPO/RTO.
- Q03 In Progress: 3 controles axe/reflow anónimos aprobados; añadir control autenticado de pantalla inicial en E2E, falta CI, revisión manual y UAT.

P0 cerrado; P1 y producción bloqueados. Solo datos sintéticos.

## v0.8.10

- Q01 In Progress: ambos CI v0.8.9 aprobaron 14/14 E2E, incluidas concurrencia, revocación y segundo TOTP; repetir con adaptador promovido. Completar cobertura de flujos especializados P0.
- Q02 In Progress: candidato S3 aprobado en auditoría/compatibilidad; promover artefacto auténtico, 29 avisos residuales sin altos/críticos. Mantener MinIO privado y lock congelado. Pendientes imágenes, remediación/aceptación residual, recuperación coordinada y objetivos institucionales.
- Q03 In Progress: axe/reflow anónimo y pantalla institucional autenticada aprobados; resto de pantallas, revisión manual, WCAG/UAT pendientes.

P0 cerrado; P1 y producción bloqueados.

## v0.8.11

- Q01 In Progress: v0.8.10 14/14 E2E en ambos pipelines, SDK verificado. Añadir denegación de nueve recursos especializados tras pérdida de ámbito; faltan flujos positivos completos de derivación, representación, aprobación y cierre normal/crítico.
- Q02 In Progress: 29 avisos residuales con rutas y rangos; sin nuevos cambios de dependencias. Restore coordinado con escritores detenidos y hash/tamaño de adjuntos limpios vinculados desde BD restaurada, pendiente CI. Faltan Keycloak, claves, cuarentena, restauración del servicio, PITR, SBOM e imágenes; objetivos RPO/RTO y aceptación pendientes.
- Q03 In Progress: axe/reflow de inicio autenticado y tres vistas anónimas aprobados; ampliar a bandeja/detalle con teclado, pendiente CI. Accesibilidad manual y UAT siguen pendientes.

Gate P0 cerrado; P1 y producción bloqueados.

Q02: primer candidato CLI de 19 avisos (Hono/Valibot/mysql2), sin cambios de lock principal y pendiente de CI.

## v0.8.12

- Q01 In Progress: 13/14 E2E en los tres CI v0.8.11. Denegación especializada no alcanzada; repetir sin reducir aserciones.
- Q02 In Progress: 29 avisos vigentes. Candidato CLI 10 avisos, auditoría y SQL aprobados, E2E fallido; no promover. Repetir patch exacto. Restore coordinado omitido por fallo E2E; desacoplarlo cuando stack sano y E2E intentado; fail closed ante ausencia de fixtures. Falta recuperación de Keycloak/claves, PITR, imágenes/licencias y aceptación.
- Q03 In Progress: bandeja supera reflow, detalle falla a 320 px. Corrección CSS y diagnóstico sin ocultar contenido; pendiente navegador real, accesibilidad manual y UAT.

Gate P0 cerrado; P1 y producción bloqueados.

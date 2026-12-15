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

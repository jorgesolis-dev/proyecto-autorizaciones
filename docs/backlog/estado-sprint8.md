# Sprint 8 — Gate P0 / v0.8.0

| Ticket | Incremento | Estado |
|---|---|---|
| Q01 | Corrección de tipos de paginación, matriz de política y pruebas negativas/concurrencia HTTP; BD limpia/upgrade | In Progress: CI integral pendiente |
| Q02 | Build MinIO desde fuentes fijadas; restauración sintética de PostgreSQL y objetos; evidencia CI | In Progress: construcción, restore, escaneo, PITR y hardening pendientes |
| Q03 | Reflow/controles nativos y nuevos tests axe/teclado | In Progress: navegador real, UAT y revisión manual pendientes |

Sin P1. Gate cerrado: no existe evidencia completa de 59 operaciones P0, E2E normal/crítico, seguridad, recuperación, accesibilidad o aprobación institucional. Resolver todos los fallos de CI; verificar lockfile, imágenes y licencias. Simular pérdida y recuperación coordinada de BD, objetos, claves y Keycloak; medir RPO/RTO y contrastar con objetivos institucionales. No utilizar información real.

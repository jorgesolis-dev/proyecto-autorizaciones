# Informe de validación — Sprint 1

## Comprobaciones ejecutadas en el entorno de generación

- Node.js 22.16.0 y TypeScript 5.8.3 disponibles.
- `tsc -p packages/config/tsconfig.json`: compilación real del paquete sin dependencias externas, exit 0.
- `node --test packages/config/tests/config.test.mjs`: 4 pruebas reales, 4 exitosas, 0 fallos (puertos válidos/inválidos, URL PostgreSQL y bloqueo de entorno distinto de local/test).
- `python3 scripts/check_sources.py`: PASS. 100 operaciones API y 1478 referencias locales resueltas, catálogo de capacidades concordante, 44 tablas/modelos, 22 enums, huella SHA-256 del baseline sin cambios, F01–F07 y 10 workspaces.
- JSON y YAML: parseo de todos los archivos de configuración y contrato sin errores. YAML parseado no equivale a validar semántica de Docker Compose, GitHub Actions u OpenAPI.
- TypeScript transpileModule: fuentes TS/TSX comprobadas sintácticamente (20 archivos, sin diagnósticos); no es typecheck integral, no resuelve dependencias.
- `bash -n scripts/bootstrap-db.sh`, `node --check packages/database/tests/idempotency.test.mjs` y `node --check eslint.config.mjs`: sintaxis válida.

## Bloqueos

El entorno carece de Docker, PostgreSQL/psql, pnpm y módulos npm requeridos. `npm view pnpm version --fetch-retries=0` falló con EAI_AGAIN (resolución DNS de registry.npmjs.org). No se inventó lockfile. No se instalaron dependencias de la aplicación ni se ejecutaron sus builds completos.

## Pruebas preparadas, NO ejecutadas

| Prueba | Dónde |
|---|---|
| Instalar dependencias y generar lockfile | README / CI |
| Redocly OpenAPI lint, generación de tipos y Prisma validate/generate | pnpm check:ci |
| Lint, build y typecheck de todas las apps | pnpm check:ci |
| Migraciones PostgreSQL 17, invariantes y roles mínimos | CI / tests SQL |
| Repetición del seed, 14 categorías y cuentas desactivadas | foundations.sql |
| Inmutabilidad de consumo de sesión | registration-consumption.sql |
| Carrera de claves idempotentes, replays y rollback | idempotency.test.mjs |
| Render real React, proxy, catálogo HTTP, mobile y axe | Playwright foundations.spec.ts |
| Pipeline GitHub, escaneo secretos y auditoría de dependencias | .github/workflows/ci.yml |

No se ejecutó el Compose ni se publicaron imágenes/servicios/repositorios. No se hicieron pruebas de integración completas, carga, pentest, accesibilidad WCAG integral o certificación normativa.

## Trazabilidad F01–F07

| Ticket | Implementación entregada | Estado |
|---|---|---|
| F01 | ADR y matriz de políticas con roles propuestos | Pendiente responsables nominales, fechas y aprobaciones |
| F02 | 4 aplicaciones, 6 paquetes, Compose, pipeline | Código entregado; build/arranque integral pendiente |
| F03 | Baseline original, Prisma 7, roles y smoke SQL | Migración real, drift, TLS de producción y validación pendientes |
| F04 | Contrato 100 ops, generación y cliente, catálogo GET, filtro, rate limit, validación | Cliente generado/validador real, DTOs de comandos y pruebas HTTP pendientes |
| F05 | CSS/tokens, primitives, layouts, timeline, tabla, stepper y estados | UI base entregada; axe, responsive real y biblioteca definitiva pendientes |
| F06 | Seed local, catálogo 14 categorías, 5 roles, capacidades, calendario y 5 usuarios desactivados | Ejecución y repetición pendientes |
| F07 | Migración aditiva, repositorio idempotente, consumo único de sesión y pruebas | Ejecución PostgreSQL pendiente; comando real de alta y control de replay autorizado aún no integrados |

Ningún ticket se declara Done. Único endpoint de negocio implementado: GET /api/v1/public/catalogs. Los dos procesos NestJS exponen /health/live y /health/ready. El resto de las operaciones siguen siendo contrato objetivo. No hay OIDC, OTP, ABAC operativo, workflow, notificaciones, antivirus ni procesamiento de outbox activos. Las vistas de backoffice son fixtures sin acceso a datos reales.

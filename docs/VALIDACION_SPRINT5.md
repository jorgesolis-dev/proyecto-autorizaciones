# Validación efectiva — Sprint 5 / v0.5.0

Base remota: `d543b261b175ad744a1725ee612aecb7eff8e7c9`, árbol `b841b530b4624c27f0e01aedca6fabb7fb054823`. La extracción del ZIP S04 reprodujo exactamente ese árbol de 156 archivos. AGENTS.md y migraciones históricas preservados.

## Ejecutado en entorno local de generación
- Node 22.16.0, TypeScript global 5.8.3: transpilación sintáctica de 47 archivos TS/TSX sin errores. No equivale a build integral.
- `node --test packages/config/tests/*.test.mjs packages/backend/tests/*.test.mjs`: 50/50 aprobadas (12 nuevas), sin fallos; evidencia `evidence/sprint5-node-tests.tap`. Lógica de derivación, reasignación, representación, adjuntos y plazos. El mock TCP heredado no es ClamAV real.
- `tsc --noEmit --strict --noUncheckedIndexedAccess --target ES2022 --module NodeNext --moduleResolution NodeNext --skipLibCheck --types node --typeRoots /opt/nvm/versions/node/v22.16.0/lib/node_modules/ts-node/node_modules/@types packages/backend/src/operations-core.ts packages/backend/src/security-core.ts packages/backend/src/receipt-core.ts packages/backend/src/intake-core.ts packages/config/src/index.ts`: exit 0. Solo lógica independiente, no Prisma/NestJS/React completos.
- `python3 scripts/check_sources.py`: trazabilidad estática, 100 operaciones, 1.478 refs, 48 modelos, 22 enums, 10 workspaces, migraciones históricas y contratos intactos. JSON/YAML y sintaxis shell verificables.
- `npm ping --fetch-retries=0 --fetch-timeout=5000`: EAI_AGAIN DNS. Docker, PostgreSQL y pnpm no disponibles. Sin lockfile generado artificialmente.

## Resultado real CI anterior (S04, run 49542517691)
- Dependencias instaladas, Redocly y Prisma validate aprobados. Quality falló en ESLint porque `scripts` solo contiene archivos no configurados; corregido el glob a `apps packages`, pendiente ejecutar de nuevo. Integration falló con `pull access denied` en `minio/mc:RELEASE.2025-04-16T18-13-26Z`. Se parametrizan ambas imágenes; no se adopta mirror no aprobado. Verificar disponibilidad e integridad de imágenes compatibles antes de arrancar. No se ejecutaron pasos posteriores de esos jobs. No es evidencia de build S05.

## Preparado, no ejecutado localmente
- `pnpm check:ci`, `pnpm audit --audit-level high`, `docker compose up -d --build --wait --wait-timeout 600`, migración #6 sobre PostgreSQL limpio y upgrade S04, seed, constraints y permisos.
- `docker compose run --rm --no-deps migrate bash -c 'psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/operations.sql'` (fixtures transaccionales, rollback). Incluido en CI. Casos: historial y unicidad, representación con evidencia, revocación, tick y deduplicación, routing y acuse, least privilege. No se afirma ejecución SQL real.
- Pruebas integradas HTTP/E2E de las nuevas rutas, concurrencia real, MinIO/ClamAV y recuperación, accesibilidad y carga del worker siguen pendientes. No declarar G02–G06 Done. UI usa UUID manual para catálogos aún no implementados. Representación y adjuntos externos mantienen política restrictiva; cobertura de alertas y retención no aprobadas.

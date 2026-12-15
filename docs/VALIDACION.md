# Validación efectiva — Sprint 7 / v0.7.0

Base GitHub `03c419fde4d45d88eef8a1311006ad3da6c7b87d`, árbol `d0974840981e500a85c1e81445ce86906f78c03a` (186 blobs). ZIP S06 reconstruyó exactamente ese árbol con Git; AGENTS.md y siete migraciones previas intactos.

## Ejecutado
- Node v22.16.0: `node --test packages/config/tests/*.test.mjs packages/backend/tests/*.test.mjs`: 68/68 aprobadas (7 nuevas), 0 fallos, 0 skips. Evidencia `evidence/sprint7-node-tests.tap`.
- TypeScript global, compilación estricta de config y módulos puros (security-core, receipt-core, clam, intake-core, operations-core, communications-core, closure-core); complaint-policy se transpila por depender del tipo Prisma. No equivale a typecheck integral. Transpilación sintáctica de 52 TS/TSX sin errores.
- `python3 scripts/check_sources.py`: 100 operaciones y 1479 refs resueltas, 48 modelos/22 enums, 10 workspaces, hashes y cobertura del backlog. JSON/YAML y shell verificados estáticamente.
- `npm ping --fetch-retries=0 --fetch-timeout=4000`: EAI_AGAIN DNS. No se dispone de Docker, PostgreSQL ni pnpm en el entorno de trabajo; no se inventa lockfile.

## CI S06 (consulta real)
[Run 49567498383](https://github.com/jorgesolis-dev/proyecto-autorizaciones/actions/runs/49567498383): failure. Instalación exitosa; quality 152623634781 falló en `@nexo/backend` TS2308 (doble exportación `sensitivities`), corregida en S07 haciendo canónica la exportación de intake-core. No se declara build aprobado. Integration 152623635683 falló con pull access denied para `minio/minio:RELEASE.2025-04-22T22-12-26Z`, antes de ejecutar SQL, ClamAV y navegador. Se mantienen imágenes configurables y gate de procedencia/compatibilidad; sin mirror no verificado.

## Preparado, no ejecutado
`pnpm check:ci`, `pnpm audit --audit-level high`, `docker compose up -d --build --wait --wait-timeout 600`; `packages/database/tests/closure.sql` agregado al pipeline. Incluye escenario sintético de respuesta aprobada, rechazo de cierre sin aprobación, autoaprobación, última decisión negativa, epoch revocado, resolución tardía, estado terminal inmutable, rechazo con vínculo y mínimo privilegio. No se ejecutó SQL real, build integral, upgrade de S06, HTTP E2E, accesibilidad, concurrencia ni entrega de correo terminal. La verificación de firma, datos y roles sigue requiriendo integración. Mantener R04–R05 en In Progress y prohibir datos reales.

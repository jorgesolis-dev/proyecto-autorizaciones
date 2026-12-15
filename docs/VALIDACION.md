# Validación efectiva — Sprint 6 / v0.6.0

Base remota: `50cdb83be98861fd8563239c76a5bf90f1dcd1cc`, árbol `94d6721e963f6b21a26c96d6e406b8ad87aa9245`. ZIP S05 y árbol remoto coincidieron en los 172 archivos, rutas, modos y huellas Git. AGENTS.md y seis migraciones previas preservados.

## Ejecutado localmente
- Node 22.16.0; `node --test packages/config/tests/*.test.mjs packages/backend/tests/*.test.mjs`: 61/61 aprobadas, 11 nuevas, sin fallos ni skips. Evidencia `evidence/sprint6-node-tests.tap`. Valida reglas puras, no ejecución HTTP/SQL real.
- TypeScript global: typecheck estricto de la lógica independiente (config y backend core, incluyendo communications-core), exit 0; transpilación sintáctica de 49 archivos TS/TSX (apps, packages, tests), sin errores. No equivale a build completo.
- `python3 scripts/check_sources.py`: PASS, 100 operaciones OpenAPI, 1.479 referencias, 48 modelos Prisma, 22 enums, 10 workspaces, hashes de migraciones y controles estructurales. JSON/YAML y shell comprobados estáticamente.
- Consulta de registro npm falló por EAI_AGAIN DNS. Sin pnpm, Docker ni PostgreSQL en el entorno local. Sin lockfile ficticio.

## CI anterior efectivamente consultado
S05 [run 49546814639](https://github.com/jorgesolis-dev/proyecto-autorizaciones/actions/runs/49546814639), concluido en failure. Quality 152550143525: instalación exitosa, typecheck falló TS2742 en cliente Prisma generado (`DbNull`, `JsonNull`, `AnyNull` y tipos asociados), auditoría de dependencias/secretos omitida. Se añade dependencia directa `@prisma/client-runtime-utils@7.0.0`, consistente con la versión instalada transitivamente; corrección propuesta, no certificada. Integration 152550144073: pull access denied en `minio/minio:RELEASE.2025-04-22T22-12-26Z`; no llegó a arrancar stack ni a ejecutar SQL/E2E. No se adopta mirror no verificado. S04 había fallado también en minio/mc. Se mantienen imágenes configurables y gate de revisión de procedencia y compatibilidad. No ocultar fallos de CI.

## Preparado, no ejecutado localmente
`pnpm check:ci`, `pnpm audit --audit-level high`, `docker compose up -d --build --wait --wait-timeout 600`, migración #7 en base limpia y upgrade S05, generación del cliente, pruebas integradas y navegador. Incluido en workflow: `psql -X -v ON_ERROR_STOP=1 -f packages/database/tests/communications.sql` mediante migrator; fixtures sintéticos con rollback, casos de autoaprobación, versiones/revisiones obsoletas, revocación, rechazo, publicación atómica, inmutabilidad, aviso no sustantivo, SLA tardío y lease de notificación. La prueba SQL no se ejecutó en este entorno. Faltan pruebas HTTP multiusuario, concurrencia, accesibilidad, correo, restauración y seguridad real. No declarar R01–R03 Done. No producción ni datos reales.

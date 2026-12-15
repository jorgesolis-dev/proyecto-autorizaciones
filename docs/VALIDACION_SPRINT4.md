# Validación efectiva — Sprint 4 / v0.4.0

Base `main` 4ae3c123ed8606fd7ccdaf4c5a9fa56f604ae63d. ZIP S03 de 137 archivos y AGENTS.md: huella del manifiesto S03 `6b06e8c1539f53f5061cec73ce913945a1e7d37182f1a97a09a501cf1ff7df78`; AGENTS.md blob `78e9c0087bf5faac3bba75349ac6e27e6d5ab1d0`. Se conserva base remota de 138 archivos.

## Ejecutado
- Node 22.16.0 y TypeScript global: compilación estricta de `intake-core`, `receipt-core`, `security-core`, `clam` y configuración con tipos Node disponibles. `complaint-policy` transpilado sin resolver tipos Prisma. No equivale a typecheck del monorepo.
- `node --test packages/backend/tests/*.test.mjs packages/config/tests/*.test.mjs`: **38/38 aprobadas**, 26 heredadas + 12 nuevas; 0 fallos, 0 omitidas. Evidencia `evidence/sprint4-node-tests.tap`. Las pruebas nuevas cubren DTOs, preservación del texto, fechas, representación, IDs/adjuntos, base32, estados públicos, grants, sensibilidad y riesgos, calendario/hábiles/feriados, tiempo corrido y fallo cerrado. El mock TCP heredado no es ClamAV real.
- `python scripts/check_sources.py`: 100 operaciones, 1.478 referencias, 44 tablas baseline, 47 modelos, 22 enums, 10 workspaces, cuatro migraciones históricas y contratos intactos, tickets S01–S04 trazados.
- Transpilación sintáctica 41 TS/TSX, 0 errores, `evidence/sprint4-syntax.txt`. JSON/YAML parseados y scripts shell validados con `bash -n`.
- `npm ping --fetch-retries=0 --fetch-timeout=4500`: EAI_AGAIN registry.npmjs.org. Docker, psql y pnpm no disponibles. No se ha generado lockfile. No se incluyen logs npm privados, artefactos dist, `.env`, ni dependencias en el ZIP.

## Preparado, NO ejecutado
- `pnpm install`, Redocly, Prisma validate/generate, lint, typecheck, build completo, auditoría dependencias/secretos y ejecución GitHub Actions.
- Migración #5 sobre PostgreSQL real (fresh y upgrade S03), restricciones, permisos, fixture, `packages/database/tests/intake.sql` y pruebas SQL heredadas. No afirmar validez SQL/Prisma integrada solo por inspección.
- `tests/e2e/intake.spec.ts`: OTP real, contacto errado, CSRF, IDs ajenos, subida limpia, dos altas concurrentes, replay, consumo único, seguimiento de otro número, descarga y representante con riesgo. `identity.spec.ts`: clasificación e historial, idempotencia, versión obsoleta, riesgo y pérdida de acceso. Pruebas reales de rollback ante fallo de MinIO y comprobación detallada de persistencia/representación necesitan ampliación. Browser/a11y y CI pendientes.

## Riesgos y gates
- No hay transacción distribuida SQL/S3; conciliación manual de huérfanos, recuperación y política de retención pendientes. Fallo cerrado en lectura y promoción. No se ha probado IAM ni ClamAV reales. No se otorga alcance de representación por OTP ni se habilita producción. La representación decisoria, recálculo general y worker SLA son S05. La respuesta institucional S06. No se declaran tickets Done ni compatibilidad integral hasta resolver gates.
- Semántica de días hábiles, sensibilidad preventiva por categoría, política de acceso conservadora y bloqueo de retirada de riesgo actual son decisiones provisionales documentadas en ADR-004.

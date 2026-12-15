# Validación efectiva — Sprint 3 / v0.3.0

## Ejecutado en el entorno de generación

- Baseline recuperado del ZIP v0.2.0 (113 archivos). Las tres migraciones anteriores y los dos contratos API se compararon byte por byte; coinciden. `scripts/check_sources.py`: 100 operaciones, 1.478 referencias, 44 tablas baseline, 46 modelos y 22 enums, diez workspaces.
- Compilación estricta de módulos independientes `receipt-core`, `clam`, `security-core` y configuración, usando TypeScript global y tipos Node existentes. `complaint-policy` transpilado sin resolver tipos Prisma. No equivale a typecheck integral.
- `node --test` de backend/config: **26/26 aprobadas**, 18 heredadas + 8 nuevas; ver `docs/evidence/sprint3-node-tests.tap`. El mock TCP local ejecuta casos clean, found, error, truncado y timeout. No es el motor ClamAV.
- Transpilación sintáctica: 33 TS/TSX, 0 errores sintácticos (no resolución de dependencias/tipos). JSON, YAML y scripts shell parseados, referencias preservadas. Ver `docs/evidence/sprint3-syntax.txt`.
- `npm ping`: `EAI_AGAIN registry.npmjs.org`. No Docker, psql ni pnpm disponibles en PATH. No existe lockfile generado auténticamente.

## Preparado pero NO ejecutado

- Instalación npm/pnpm, generación/validación Prisma, build completo React/NestJS, lint/contratos Redocly y auditoría de dependencias.
- Docker Compose, SQL/migración #4, seed y grants; integración de roles y filtros Prisma; concurrencia real y transacción de idempotencia.
- Keycloak+TOTP, cookies Secure, Mailpit SMTP, OTP real y revocación, MinIO IAM/cuarentena, lifecycle, ClamAV y firmas actualizadas, EICAR estándar inocuo; E2E Playwright y accesibilidad. `tests/e2e/receipt.spec.ts`, `tests/e2e/identity.spec.ts`, `apps/worker/tests/clam.integration.test.mjs`, CI actualizado.

## Límites

Solo local/test con fixtures. No afirmar funcionamiento integral. Firma básica de archivo + escaneo no equivale a análisis profundo/CDR. No implementar alta, descarga, representación o asociación permanente antes de S04. No operar con datos reales. Las estimaciones y políticas institucionales se mantienen pendientes. Revisión de seguridad, dependencias y configuración productiva obligatorias.

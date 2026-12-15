# Informe de validación — Sprint 2 (v0.2.0)

## Evidencia real en este entorno

- Se recuperó y descomprimió el ZIP `nexo_salud_sprint1_v0.1.0.zip`. No se reconstruyó a partir del repositorio GitHub parcial. Todos los archivos originales están presentes; se modificaron archivos de integración y se añadieron nuevos. Las migraciones S01 (baseline y F07), el OpenAPI y catálogo de permisos coinciden byte por byte con el ZIP original.
- Node 22.16.0 y TypeScript 5.8.3 disponibles. `tsc` compiló realmente el paquete config y `security-core.ts` en modo estricto usando tipos Node instalados globalmente. `complaint-policy.ts` se transpiló a JS para probar su lógica pura (import Prisma solo de tipos; no typecheck Prisma). No equivale a compilar el backend completo.
- `node --test packages/backend/tests/*.test.mjs packages/config/tests/config.test.mjs`: **18/18 exitosas, 0 fallos** en la última ejecución: 11 tests nuevos de tokens, PKCE/nonce/CSRF, cookies, MFA, expiración/revocación, matriz de permisos y backoff; 3 de predicado de filtrado; 4 heredados de configuración. La primera prueba del predicado falló por transpilación CJS del script de verificación bajo paquete ESM; se corrigió a ESNext y se repitió. Esto no verifica JWT real, Prisma generado ni flujos OIDC.
- TypeScript `transpileModule`: **26 archivos TS/TSX, 0 diagnósticos sintácticos**. No es typecheck integral.
- `python3 scripts/check_sources.py`: PASS, 100 operaciones, 1.478 referencias OpenAPI, 45 modelos (44 baseline + oidc_transactions), 22 enums, hashes baseline y F07/OpenAPI/permisos, F01–F07 y A01–A04, 10 workspaces. No es validación integral OpenAPI/Prisma/SQL.
- 26 JSON y 5 YAML parseados correctamente; bash -n bootstrap y node --check de scripts mjs superados.
- Chromium/Playwright: se intentó una prueba aislada de cookies Secure sobre localhost; la navegación al servidor HTTP de prueba fue bloqueada por la política del navegador del entorno (`ERR_BLOCKED_BY_ADMINISTRATOR`). Resultado **bloqueado**, no se verificó comportamiento de cookies ni se ejecutó la aplicación o Keycloak.

## Bloqueos

No hay Docker Engine, PostgreSQL/psql, pnpm ni dependencias de aplicación en este entorno. `npm ping --fetch-retries=0` devolvió EAI_AGAIN para registry.npmjs.org. No se generó `pnpm-lock.yaml`, no se descargaron imágenes ni se ejecutaron migraciones ni contenedores. Se deben generar lockfile, clientes Prisma/OpenAPI, instalar y validar dependencias reales. No declarar F01–F07 ni A01–A04 Done. Las versiones nuevas de los componentes son pins de referencia no comprobados mediante instalación; auditoría de dependencias transitivas, imágenes y pins heredados pendiente.

## Preparadas, NO ejecutadas

| Prueba | Archivo / comando |
|---|---|
| Instalación, typecheck, build, lint, Prisma validate, Redocly, generación de cliente y audit | `pnpm check:ci`, `pnpm audit --audit-level high` |
| Migración baseline/F07/S02, seed y privilegios reales | Compose migrate / SQL smoke, foundations, registration-consumption, security |
| Idempotencia y carrera de dos llamadas con la misma clave F07 | idempotency.test.mjs (alta real aún no existe) |
| Transacción OIDC único uso, invalidación por rol, audit rollback e inmutabilidad | packages/database/tests/security.sql |
| Integración worker con BD: rollback outbox, dispatch y claim concurrentes, lease vencido, fencing, backoff y terminal, SMTP local y payload inválido | apps/worker/tests/jobs.integration.test.mjs (worker detenido) |
| Portal catálogo real, responsive, axe; sesión anónima denegada y callback inválido | tests/e2e/foundations.spec.ts |
| Keycloak real: enrolamiento TOTP inicial, login, cookie, permisos, CSRF negativo, logout y replay de cookie | tests/e2e/identity.spec.ts (realm nuevo) |
| CI GitHub Actions, instalación, Compose, pruebas y escaneo | .github/workflows/ci.yml |

La prueba real de firma/issuer/audience/ACR depende de JOSE y Keycloak; los tests ejecutados solo validan el predicado de claims tras verificación. No se midió seguridad de producción ni carga. Queda pendiente una prueba real de ACR ausente, issuer erróneo, nonce y firma manipulados, IdP deshabilitado/rotación de keys, revocación concurrente e integración del predicado ABAC con consulta de casos. No se implementó logout global de Keycloak, rate limits distribuidos, cifrado de secretos OTP futuros ni monitor/alertas automáticas; runbook y estado terminal sí. No hay bandeja persistida, registro externo, permisos de casos/adjuntos ni envío de mensajes reales. API con cuatro operaciones de identidad y catálogo público; las demás 95 operaciones no están implementadas.

## Trazabilidad

| Ticket | Código entregado | Estado |
|---|---|---|
| F01–F07 | Fundaciones preservadas; grants, seed y tests actualizados | Gate pendiente |
| A01 | BFF OIDC/MFA, realm local, sesiones, CSRF, UI de acceso | Código y lógica pura; IdP real y cookie en app pendientes |
| A02 | RBAC real en sesión, políticas y predicado ABAC de casos, triggers de versión | Lógica pura validada; consultas reales A05 y grants institucionales pendientes |
| A03 | Append-only, transacción de sesión, audit de acceso y decisiones | Código; SQL y rollback real pendientes |
| A04 | Dispatch, claim, retry, fencing, terminal, SMTP Mailpit y runbook | Código y backoff validados; integración DB/SMTP pendiente |

No publicar esta versión en producción. El proyecto de GitHub no se modificó en esta entrega. Ver instrucciones y decisiones en README y docs/security/sprint2.md. El informe Sprint 1 se conserva por separado.

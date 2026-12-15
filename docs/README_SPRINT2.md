# Nexo Salud — Sprint 2 / Identidad y seguridad

**v0.2.0-local**. Evolución del ZIP Sprint 1, no un MVP completo ni software autorizado para producción. Únicamente datos sintéticos. F01–F07 y A01–A04 no se declaran Done: queda el gate de instalación e integración real.

## Inicio rápido

Requisitos: Docker Engine + Compose v2, internet, puertos libres 5432, 5173, 5174, 8080, 8025. No se debe exponer la red local. Desde raíz:

```bash
cp .env.example .env
# Editar .env y sustituir OIDC_SESSION_KEY por el resultado de:
openssl rand -hex 32
# Los demás valores son ejemplos locales. Usar contraseñas URI-safe o codificadas.
docker compose up -d --build --wait --wait-timeout 420
docker compose ps
```

- Portal (sin registro real): http://127.0.0.1:5173
- Backoffice (usar exactamente este host y puerto para OIDC y cookies): http://localhost:5174
- Keycloak: http://keycloak.localhost:8080 (el navegador Chromium normalmente resuelve *.localhost a loopback; si no, mapear `keycloak.localhost` a `127.0.0.1` en hosts local).
- Mailpit, correo sintético: http://127.0.0.1:8025
- PostgreSQL local: 127.0.0.1:5432 (sin credenciales reales). API y worker no se publican al host.

La clave de sesión es un secreto local, no se debe commitear. El cliente confidencial y la contraseña de identidades del realm son fixtures públicos, deliberadamente inválidos fuera de local/test. Las cookies `Secure` se mantienen para localhost; no se deshabilitan para evitar problemas de navegador. El transporte HTTP del IdP y Vite son excepciones estrictas de desarrollo; en otro entorno se exige TLS real y separación de hosts. No acceder al backoffice por la IP 127.0.0.1, porque rompe la configuración OIDC y cookies. No reutilizar el realm de demo.

### Primer ingreso

1. Entrar en el backoffice y pulsar **Iniciar sesión institucional**.
2. Keycloak solicita usuario y contraseña. Usuarios sintéticos `operador`, `area`, `supervisor`, `admin-nexo`, `auditor`; contraseña de fixture `LocalDemo-Only-2026!` (ver `infra/keycloak/nexo-realm.json`).
3. En el primer ingreso enrolar TOTP con un autenticador de prueba y confirmar el código de seis dígitos. No usar el dispositivo institucional ni una semilla de producción. Los ingresos siguientes solicitan contraseña y TOTP. La API exige `acr=2` y `auth_time` fresco de un ID token firmado; no acepta MFA solo por correo/usuario/rol.
4. La aplicación muestra roles y capacidades del usuario preaprovisionado por `issuer+subject`. El admin no ve opción de bandeja. La bandeja persistida se implementa en S03; no hay acceso a reclamos reales ni bypass.
5. Cerrar sesión revoca la sesión local y elimina la cookie. El próximo login exige autenticación fresca (`prompt=login`); logout global/backchannel de Keycloak aún pendiente.

Si el realm, los subjects, el ACR o las cookies no funcionan, investigar el gate de integración. No relajar MFA, issuer, nonce, Secure ni comprobaciones de sesión para hacer pasar una demo. El import de realm solo se aplica al crearlo; para repetir la prueba de enrolamiento usar una instalación efímera nueva. `docker compose down` conserva datos. `docker compose down -v` **borra la base y los datos de Keycloak**; usar solo para reiniciar un entorno descartable.

## Qué contiene

- Código del Sprint 1 preservado con ajustes explícitos. Aplicaciones React, API y worker NestJS; seis paquetes compartidos; documentación de las etapas anteriores.
- Tres migraciones: baseline de 44 tablas sin cambios, F07 sin cambios, S02 agrega `oidc_transactions`, triggers de versión de autorización e índices de recuperación. Total 45 modelos y 22 enums.
- Endpoints de identidad: `GET /api/v1/internal/auth/login`, `GET /api/v1/internal/auth/callback`, `GET /api/v1/internal/auth/session`, `POST /api/v1/internal/auth/logout`. Se conserva `GET /api/v1/public/catalogs` y health de ambos servicios. Los demás 95 endpoints de negocio siguen siendo contrato objetivo.
- BFF OIDC: PKCE S256, state vinculado a cookie, nonce, verificación RS256 issuer/audience/exp/iat/ACR/nonce/auth_time/azp, sesiones opacas hash, expiración, revocación, CSRF, roles DB y proyecciones. No almacenar ID/access/refresh tokens ni OTP en el frontend.
- `security-core.ts` y `complaint-policy.ts`: capacidades y ámbito por sede/área, sensibilidad, grants y predicado Prisma para aplicar antes de paginar. El adaptador aún no está conectado a la bandeja A05; no se concedió SELECT sobre reclamos a la API.
- `audit.ts`: eventos append-only con metadata acotada; sesión y outbox se guardan en la misma transacción. Se registra login, rechazo de login, consulta de sesión, logout y denegación de capacidad/CSRF. Auditoría de casos/adjuntos se integrará cuando existan esas operaciones.
- Worker durable PostgreSQL: dispatch transaccional, claim SKIP LOCKED, lease, fencing, backoff, recuperación y estado terminal; Mailpit local para notificación genérica `@example.invalid` (sin OTP, caso ni texto clínico), dedupe y Message-ID estable. SMTP no garantiza entrega exactamente una vez.

## Validar y construir

Node 22.16.0 / pnpm 10.18.3; primera instalación requiere internet. No se entrega lockfile ficticio: generar, revisar, versionar y luego usar `--frozen-lockfile`. Auditar dependencias y actualizar los pins heredados antes de cualquier piloto.

```bash
corepack enable
pnpm install --no-frozen-lockfile
pnpm check:static
pnpm check:ci
pnpm audit --audit-level high
```

`pnpm check:ci` valida contrato/Prisma, lint, typecheck, build y unit tests. El Compose construye automáticamente los cuatro servicios de aplicación. Para pruebas completas usar Compose y no el dev server suelto, porque la API usa hostname de backchannel Docker. Las pruebas de base de datos se ejecutan con un migrator separado y una BD descartable.

```bash
# Migraciones y restricciones; rollback de fixtures SQL.
docker compose run --rm --no-deps migrate bash -c 'psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/smoke.sql && psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/foundations.sql && psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/registration-consumption.sql && psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/security.sql && node --test packages/database/tests/idempotency.test.mjs'
# Pruebas del worker con cola aislada; URL es el ejemplo local, adaptar si se cambió contraseña.
docker compose stop worker
docker compose run --rm --no-deps -e TEST_API_DATABASE_URL=postgresql://nexo_api:local_api_change_me@postgres:5432/nexo worker node --test apps/worker/tests/jobs.integration.test.mjs
docker compose start worker
# Realm recién importado, sin TOTP enrolado del usuario operador.
pnpm exec playwright install chromium
pnpm test:e2e
```

CI en `.github/workflows/ci.yml` contiene estas pruebas, escaneo y auditoría, con limpieza del entorno efímero. No se ejecutó aquí. Ver `docs/VALIDACION.md`, `docs/security/sprint2.md` y `docs/runbooks/worker.md`. `docs/VALIDACION_SPRINT1.md` y `docs/README_SPRINT1.md` conservan la evidencia previa; no son instrucciones actuales. No cambiar baseline histórico ni ejecutar `prisma db push`.

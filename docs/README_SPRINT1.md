# Nexo Salud — Sprint 1 / Fundaciones

Repositorio fuente para entorno **local/test exclusivamente**. No es un sistema de reclamos operativo ni una release autorizada para datos sanitarios. Corresponde a tickets F01–F07 de `docs/backlog/backlog.md`. Contiene el contrato y los modelos de las siguientes fases, pero no implementa todas sus operaciones.

## Inicio rápido con Docker

Requisitos: Docker Engine + Compose v2, internet para descargar imágenes y dependencias, puertos 5432/5173/5174 libres. Copiar `.env.example`; usar únicamente valores de prueba locales (las contraseñas deben ser seguras para URI o estar codificadas). Ejecutar desde raíz:

```bash
cp .env.example .env
# revisar .env; jamás usar estas credenciales fuera del equipo local
docker compose up -d --build --wait --wait-timeout 300
docker compose ps
```

- Portal: http://localhost:5173 — el registro muestra catálogos reales de PostgreSQL pero no recibe datos personales.
- Backoffice: http://localhost:5174 — navegación y bandeja de ejemplo (fixtures, no datos de BD).
- API/worker internos no publican sus puertos al host. API se expone por proxy del portal solo `/api/v1/public`; backoffice solo `/api/v1/internal`. Healthcheck: `docker compose exec api node -e 'fetch("http://127.0.0.1:3000/health/ready").then(async r=>console.log(r.status,await r.text()))'`.
- Catálogo: `curl -i http://localhost:5173/api/v1/public/catalogs`.
- Para detener: `docker compose down`. `docker compose down -v` **elimina** los datos locales; usar únicamente si se quiere reiniciar una BD de prueba.

El contenedor `migrate` aprovisiona roles de login separados, aplica baseline + F07, carga catálogos y seed sintético y aplica privilegios mínimos. Puede repetirse sin duplicar catálogos. Las cuentas sintéticas no están activas; no hay IdP ni contraseñas de usuarios. El worker solo publica health, no consume jobs.

## Desarrollo con Node

Node 22.16.0, pnpm 10.18.3 (`corepack enable` o `npm install -g pnpm@10.18.3`). El ZIP no contiene `node_modules`, binarios generados ni `pnpm-lock.yaml`: el entorno de generación no pudo acceder a npm. Primera instalación: `pnpm install --no-frozen-lockfile`; revisar y guardar el lockfile, auditar y luego usar `pnpm install --frozen-lockfile`. No confundir versiones directas con resolución reproducible de transitivas.

```bash
pnpm contract:validate
pnpm db:validate
pnpm generate
pnpm lint
pnpm typecheck
pnpm build
pnpm test
```

Para desarrollo local de API/frontends con BD ya inicializada: detener api/worker/portal/backoffice en Compose, mantener PostgreSQL; exportar `NEXO_ENV=local`, `DATABASE_URL` de nexo_api, `API_PORT=3000`, `ALLOWED_ORIGINS=http://localhost:5173,http://localhost:5174`; iniciar `pnpm --filter @nexo/api dev`. En otra terminal exportar `DATABASE_URL` del worker y ejecutar `pnpm --filter @nexo/worker dev`; en dos más, `pnpm --filter @nexo/portal dev` y `pnpm --filter @nexo/backoffice dev`. Ejecutar `pnpm build` cuando cambien fuentes backend/paquetes; `node --watch` observa compilados. No usar usuario migrator en API. Para cambiar schema, preparar migración explícita revisada; no usar `db push`.

## Estructura

- `apps/{portal,backoffice,api,worker}`: aplicaciones separadas.
- `packages/{config,contracts,api-client,database,backend,ui}`: librerías compartidas; contratos y Prisma se generan antes del build.
- `packages/database/prisma/migrations`: SQL baseline de 44 tablas (huella conservada) y extensión F07.
- `packages/database/ops` / `seed`: plantilla previa, roles locales mínimos, catálogos y datos sintéticos.
- `docs`: especificación, arquitectura, ERD/diccionario, contrato OpenAPI, UX y backlog previos, ADR y políticas.
- `.github/workflows/ci.yml`: lint, tipos, pruebas, auditoría, secretos, contenedores, SQL y Playwright/axe. El workflow se entrega pero no se ejecutó en GitHub.

## Pruebas reproducibles

```bash
# En Docker stack ya iniciado. Las pruebas SQL usan transacciones con rollback.
docker compose run --rm --no-deps migrate bash -c 'psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/smoke.sql && psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/foundations.sql && psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/registration-consumption.sql && node --test packages/database/tests/idempotency.test.mjs'
pnpm exec playwright install chromium
pnpm test:e2e
# Opcional: auditoría estática con Python 3 y PyYAML
python3 scripts/check_sources.py
```

La prueba de idempotencia usa PostgreSQL real; comprueba concurrencia de dos llamadas, replay con autorización, colisión y rollback. La prueba SQL de consumo verifica la inmutabilidad; queda por probar el recorrido de dos altas concurrentes cuando se implemente el comando de alta. El repositorio de idempotencia no autoriza por sí solo: el consumidor debe autenticar, calcular hashes/HMAC, revisar alcance antes de replay y reconstruir proyecciones. No hay envío ni publicación de respuestas.

## Gate Sprint 1

Ver `docs/VALIDACION.md` y `docs/security/decisiones-pendientes.md`. Pendiente: instalar dependencias, lockfile, compilar cuatro apps, validar Prisma/SQL en PostgreSQL, OpenAPI lint completo, ejecutar CI/E2E, prueba de autorización final y revisión institucional. No declarar F01–F07 Done. El próximo sprint agrega identidad, RBAC/ABAC, auditoría operativa y outbox. No habilitar datos reales ni desplegar Compose en producción.

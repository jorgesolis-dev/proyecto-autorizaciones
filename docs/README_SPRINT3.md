# Nexo Salud — Sprint 3 / Recepción I

**v0.3.0-local** · Base exacta v0.2.0. Código de P01, P02, A05, P03. No es un MVP terminado: los gates de instalación y ejecución integrada de S01–S03 siguen pendientes. Exclusivamente datos sintéticos.

## Iniciar (Docker Compose v2 + Internet)

```bash
cp .env.example .env
# Editar .env: generar dos claves independientes y pegar cada resultado
openssl rand -hex 32 # OIDC_SESSION_KEY
openssl rand -hex 32 # RECEIPT_KEY
# Usar PORTAL_PORT=5173, puertos y hosts locales predeterminados.
docker compose up -d --build --wait --wait-timeout 600
docker compose ps
```

- Portal: http://localhost:5173; backoffice: http://localhost:5174.
- Mailpit: http://127.0.0.1:8025; Keycloak: http://keycloak.localhost:8080.
- PostgreSQL: 127.0.0.1:5432; API, worker, MinIO y ClamAV no publican puertos al host. El Compose mantiene los volúmenes previos y agrega storage y firmas antivirus. Las firmas necesitan Internet en la primera carga.
- Las cookies Secure de localhost dependen del soporte del navegador; no relajar flags. Si el host `keycloak.localhost` no resuelve a loopback, corregir la resolución local. Claves y contraseñas de `.env` son locales; no versionar el archivo. No utilizar credenciales de fixture en producción.
- `docker compose down` conserva volúmenes. `docker compose down -v` elimina datos, storage e identidades de demo: solo ambiente descartable.

## Flujo externo (sin alta definitiva)

1. Abrir Registrar; usar un correo ficticio `demo@example.invalid`. Solicitar OTP y leer el mensaje en Mailpit. Introducir sus seis dígitos; no hay OTP fijo.
2. Sesión registro de 30 min, OTP 10 min, 5 intentos, reenvío 60 s y 10 solicitudes por correo/24 h (valores de referencia). Respuestas de solicitud son genéricas para casos conocidos/desconocidos y throttled. Se bloquean direcciones que no sean `example.invalid`.
3. Cargar un PDF, PNG o JPEG sintético. Hasta 5 archivos de 10 MiB; el cliente presenta estado `CUARENTENA`, luego `LIMPIO`, `RECHAZADO` o `ERROR`. No hay endpoint de descarga habilitado. No subir datos reales. La verificación de formato es superficial (firma y límites) más antivirus; no equivale a sanitización profunda.
4. Para seguimiento, usar número `DEMOAAAA234567AB`, correo `persona@example.invalid`. Se verifica un OTP nuevo y muestra el número asociado a la sesión. El estado público detallado, respuestas, alta definitiva y asociación de archivos llegan en S04.

## Backoffice

Login institucional en `localhost:5174` con Keycloak y TOTP como S02. Usuarios sintéticos `operador`, `area`, `supervisor`, `admin-nexo`, `auditor`, contraseña de fixture `LocalDemo-Only-2026!` (realm local). Enrolar TOTP de prueba en el primer ingreso. No hay bypass de MFA. Con `operador` abrir Bandeja, ver caso normal `DEMOAAAA234567AB`, entrar al detalle e iniciar revisión (NUEVO → EN_REVISION). El caso sensible `DEMOBBBB234567AB` queda fuera de su alcance; supervisor con grant CALIDAD lo puede ver. `DEMOCCCC234567AB` pertenece a otra sede, sin scope concedido. El admin no tiene acceso implícito. El responsable de área no tiene casos asignados en este fixture. Auditores reciben proyección minimizada y no pueden revisar. La bandeja filtra por número, estado, prioridad, sede y SLA desde la UI; API incluye categoría, área, responsable, mine y rango de fechas. El cursor se firma con actor, permisos y filtros. Los SLA seed son fechas ficticias de prueba, no cálculo laboral real. No se cambia la descripción original ni se cumple primera respuesta al revisar.

## API y persistencia

18 operaciones del contrato original tienen código: 5 acumuladas S02 + 13 S03 (8 OTP/sesión, 2 uploads, 3 reclamos); health fuera de contrato. OpenAPI y catálogo de permisos originales byte por byte; restantes 82 operaciones no implementadas. Migración `202612140004_receipt` agrega `delivery_cipher` y `otp_requests`; las tres anteriores permanecen intactas. 46 modelos, 22 enums. Se conserva `docs/api` como contrato objetivo, no como prueba de ejecución.

OTP HMAC por desafío, entrega AES-GCM con clave derivada y envelope cifrado separado del outbox; worker elimina envelope al entregar/consumir/expirar. Sesiones opacas, CSRF ligado a cookie y comprobación de contacto para seguimiento. MinIO buckets privados con usuarios API/worker separados, prefijo `preflight/` de caducidad 1 día en cuarentena y 2 días en limpio. Scanner comprueba SHA-256/tamaño/tipo y solo promueve bytes efectivamente escaneados. Ante caída se reintenta y termina en ERROR; no se entrega descarga ni URLs públicas. S04 debe implementar promoción permanente antes de asociar evidencia y conciliación DB/storage. La operación storage/DB no es una transacción distribuida: lifecycle limpia los objetos huérfanos de esta fase. Las decisiones de retención productiva siguen pendientes.

## Comprobaciones

Node 22.16.0 / pnpm 10.18.3. No hay lockfile auténtico: en máquina con registro accesible, generar, auditar y versionar. No usar `prisma db push`.

```bash
corepack enable
pnpm install --no-frozen-lockfile
pnpm check:static
pnpm check:ci
pnpm audit --audit-level high
pnpm exec playwright install chromium
pnpm test:e2e # sobre Compose, realm/BD nuevos
# Antivirus real (fixture EICAR benigno):
docker compose run --rm --no-deps -e CHECK_REAL_CLAMAV=1 worker node --test apps/worker/tests/clam.integration.test.mjs
```

CI conserva pruebas SQL y worker de S02, añade pruebas de OTP, uploads, aislamiento, revisión y antivirus. Ver `docs/VALIDACION.md`, `docs/evidence/`, `docs/security/sprint3.md`, `docs/backlog/estado-sprint3.md`. Gates pendientes: dependencias, tipos completos, generación Prisma, migraciones PostgreSQL reales, Keycloak/TOTP, S3/ClamAV/Mailpit reales, E2E, auditoría y escaneo de contenedores. Prohibido desplegar con datos sanitarios reales.

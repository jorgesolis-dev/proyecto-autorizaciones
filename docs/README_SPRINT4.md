# Nexo Salud — Sprint 4 / Recepción II

**v0.4.0-local**. Base GitHub `main` en `4ae3c123ed8606fd7ccdaf4c5a9fa56f604ae63d` (Sprint 3 + AGENTS.md). Alcance P04, P05, G01. **Exclusivamente datos sintéticos en local/test.** No es un MVP terminado; siguen pendientes los gates de integración S01–S04. Reglas permanentes en [AGENTS.md](AGENTS.md).

## Iniciar (Docker Compose v2 + Internet)

```bash
git clone https://github.com/jorgesolis-dev/proyecto-autorizaciones.git
cd proyecto-autorizaciones
cp .env.example .env
# Generar dos claves independientes, copiar a OIDC_SESSION_KEY y RECEIPT_KEY:
openssl rand -hex 32
openssl rand -hex 32
docker compose up -d --build --wait --wait-timeout 600
docker compose ps
```

Portal http://localhost:5173 · Backoffice http://localhost:5174 · Keycloak http://keycloak.localhost:8080 · Mailpit http://127.0.0.1:8025. PostgreSQL loopback 5432. API/worker/MinIO/ClamAV sin puertos al host. Mantener host/puertos previstos; cookies Secure en loopback dependen del navegador. No reducir flags, no exponer servicios; no versionar `.env`. Las firmas antivirus necesitan Internet en primera carga.

Para actualizar desde S03 con volúmenes existentes, conservar claves y contraseñas locales vigentes; respaldar PostgreSQL y storage (solo sintético), actualizar `main` con `git pull --ff-only origin main`, ejecutar `docker compose up -d --build --wait --wait-timeout 600`. Comprobar que migrator y minio-init terminaron exitosamente; revisar historial y datos. No ejecutar `prisma db push`, ni modificar las migraciones publicadas. `docker compose down` conserva volúmenes, `down -v` los destruye: únicamente fixtures descartables.

## Portal externo

1. Registrar: email ficticio `demo@example.invalid`, OTP recibido en Mailpit. No existe código fijo. OTP válido 10 min, 5 intentos; reenvío 60 s, límite 10 solicitudes/contacto/día. Sesiones registro/seguimiento separadas de 30 min.
2. Opcional: subir PDF/JPEG/PNG sintético (5 total, 10 MiB c/u), seleccionar tipo, esperar LIMPIO. Rechazados y errores no se asocian. No cargar datos reales.
3. Completar reclamante, relación, paciente ficticio si corresponde, sede/servicio/categoría, fecha, descripción, riesgo actual y privacidad. Revisar y confirmar. El comprobante contiene número aleatorio de 16 caracteres, fecha, estado y aviso urgente sin PII. En envío incierto reintentar el mismo request y clave en la pantalla abierta; no se mantiene PII en localStorage. Si se recarga y pierde el comprobante, la sesión consumida impide otro alta; recuperación asistida posterior pendiente.
4. Seguimiento: usar número y mismo correo, solicitar otro OTP (respetar 60 s), consultar estado y timeline. No retorna descripción, datos de paciente, notas internas ni riesgos. Si es un tercero sin representación vigente, solo estado y fecha pública. Los casos sensibles se ocultan de forma conservadora incluso con OTP. Adjuntos autorizados y LIMPIO se sirven por API, sin URLs de storage. El envío de respuestas institucionales llega en S06. El fixture histórico `DEMOAAAA234567AB` / `persona@example.invalid` continúa disponible en ambiente fresco.

## Backoffice

Se mantienen login OIDC, TOTP y sesiones de S02. Usuarios y contraseñas sintéticos documentados en `docs/README_SPRINT3.md`. Operador consulta casos normales de su sede, inicia revisión, clasifica y marca riesgos; las mutaciones solo en EN_REVISION y requieren versión esperada, CSRF e idempotencia. El historial conserva clasificaciones previas y retiros de riesgos. Reducir prioridad o sensibilidad exige supervisor; riesgo actual fuerza CRITICA y no puede retirarse en S04. El supervisor ficticio cuenta con Calidad y Clínica solo para sede DEMO; otros scopes requieren aprovisionamiento institucional. Marcar riesgo puede retirar el acceso al actor al siguiente GET. El administrador no tiene acceso implícito. Las listas filtran antes de paginar. La UI muestra las primeras 25 clasificaciones/riesgos; API soporta cursor.

## API, persistencia y seguridad

26 operaciones del contrato tienen código (18 anteriores + 8 S04). Health fuera del contrato. El OpenAPI y catálogo de permisos se preservan byte a byte: las 100 operaciones siguen siendo el contrato objetivo. La migración aditiva `202612150005_intake` agrega `complaint_status_history`, `complaint_risks.clear_reason` y triggers de historia/adjuntos. Las cuatro anteriores son inmutables. 47 modelos Prisma, 22 enums. El alta consume una sola sesión dentro de la transacción con clasificación, objetivos SLA, auditoría e idempotencia; agrega evento outbox `complaint.received` (handler de registro, no envío de email) y alerta persistente cuando corresponde. Recalcular todos los objetivos, alertas periódicas y cobertura humana llega en G06; escalamiento crítico adelanta el objetivo inicial y crea seguimiento sin eliminar historial. No promete atención inmediata.

Los adjuntos limpios se copian desde `preflight/` a `case/<id>/<attachmentId>` con verificación de integridad. La transacción PostgreSQL solo vincula objetos copiados; no existe transacción distribuida. Los temporales conservan lifecycle previo. Objetos permanentes huérfanos ante rollback requieren reconciliación administrada, no borrado automático. Ver [seguridad S04](docs/security/sprint4.md), [runbook de storage](docs/runbooks/intake-storage.md) y [ADR](docs/adr/004-intake.md).

## Pruebas

```bash
corepack enable
pnpm install --no-frozen-lockfile
pnpm check:static
pnpm check:ci
pnpm audit --audit-level high
pnpm exec playwright install chromium
pnpm test:e2e # Compose y realm frescos
docker compose run --rm --no-deps migrate bash -c 'psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/intake.sql'
```

No existe lockfile auténtico: generar en entorno con registro npm y revisar. Validaciones efectivas y pendientes: [docs/VALIDACION.md](docs/VALIDACION.md), [evidencia TAP](docs/evidence/sprint4-node-tests.tap). [Backlog actualizado](docs/backlog/estado-sprint4.md). No marcar Done ni operar en producción hasta superar gates y aprobar las políticas institucionales. Próximo S05: derivaciones, informes, representación decisoria, SLA periódico y adjuntos internos.

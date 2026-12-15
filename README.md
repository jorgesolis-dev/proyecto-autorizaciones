# Nexo Salud — Sprint 5 / Gestión operativa

**v0.5.0-local**. Base GitHub `main` en `d543b261b175ad744a1725ee612aecb7eff8e7c9` (Sprint 4). Alcance G02–G06. **Exclusivamente datos sintéticos en local/test.** No es un MVP terminado; siguen pendientes los gates de integración S01–S05. Reglas permanentes en [AGENTS.md](AGENTS.md).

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

Para actualizar desde S04 con volúmenes existentes, conservar claves y contraseñas locales vigentes; respaldar PostgreSQL y storage (solo sintético), actualizar `main` con `git pull --ff-only origin main`, ejecutar `docker compose up -d --build --wait --wait-timeout 600`. Comprobar que migrator y storage-init terminaron exitosamente; revisar historial y datos. No ejecutar `prisma db push`, ni modificar las migraciones publicadas. `docker compose down` conserva volúmenes, `down -v` los destruye: únicamente fixtures descartables.

## Portal externo

1. Registrar: email ficticio `demo@example.invalid`, OTP recibido en Mailpit. No existe código fijo. OTP válido 10 min, 5 intentos; reenvío 60 s, límite 10 solicitudes/contacto/día. Sesiones registro/seguimiento separadas de 30 min.
2. Opcional: subir PDF/JPEG/PNG sintético (5 total, 10 MiB c/u), seleccionar tipo, esperar LIMPIO. Rechazados y errores no se asocian. No cargar datos reales.
3. Completar reclamante, relación, paciente ficticio si corresponde, sede/servicio/categoría, fecha, descripción, riesgo actual y privacidad. Revisar y confirmar. El comprobante contiene número aleatorio de 16 caracteres, fecha, estado y aviso urgente sin PII. En envío incierto reintentar el mismo request y clave en la pantalla abierta; no se mantiene PII en localStorage. Si se recarga y pierde el comprobante, la sesión consumida impide otro alta; recuperación asistida posterior pendiente.
4. Seguimiento: usar número y mismo correo, solicitar otro OTP (respetar 60 s), consultar estado y timeline. No retorna descripción, datos de paciente, notas internas ni riesgos. Si es un tercero sin representación vigente, solo estado y fecha pública. Los casos sensibles se ocultan de forma conservadora incluso con OTP. Adjuntos autorizados y LIMPIO se sirven por API, sin URLs de storage. El envío de respuestas institucionales llega en S06. El fixture histórico `DEMOAAAA234567AB` / `persona@example.invalid` continúa disponible en ambiente fresco.

## Backoffice

Se mantienen login OIDC, TOTP y sesiones de S02. Usuarios y contraseñas sintéticos documentados en `docs/README_SPRINT3.md`. Operador consulta casos normales de su sede, inicia revisión, clasifica y marca riesgos; las mutaciones solo en EN_REVISION y requieren versión esperada, CSRF e idempotencia. El historial conserva clasificaciones previas y retiros de riesgos. Reducir prioridad o sensibilidad exige supervisor; riesgo actual fuerza CRITICA y no puede retirarse en S04. El supervisor ficticio cuenta con Calidad y Clínica solo para sede DEMO; otros scopes requieren aprovisionamiento institucional. Marcar riesgo puede retirar el acceso al actor al siguiente GET. El administrador no tiene acceso implícito. Las listas filtran antes de paginar. La UI muestra las primeras 25 clasificaciones/riesgos; API soporta cursor.

## Gestión operativa S05

En el detalle, abrir Operaciones. El operador/supervisor deriva con área activa de la misma sede, motivo, plazo futuro y responsable opcional. El responsable de área acepta/rechaza; una cola sin responsable se asigna al aceptar. Un informe de investigación es interno; para devolver se requiere informe. La devolución vuelve a EN_REVISION. La reasignación finaliza la anterior, conserva historial e incrementa dos versiones. Los campos de área/usuario/adjunto en UI usan UUID (catálogos administrativos aún pendientes); consultar IDs sintéticos con psql local autorizado, no con cuentas de aplicación. Ninguna acción satisface automáticamente primera respuesta o resolución.

Representación: supervisor con capacidad explícita y grants vigentes Calidad, Legal y Privacidad; evidencia RESTRINGIDA de representación limpia, vinculada y accesible al revisor. Decisión motivada, alcance limitado, caducidad y revocación. No habilita automáticamente datos clínicos ni el envío de respuestas. Adjuntos internos PDF/JPEG/PNG: cuarentena, escaneo asíncrono, descarga con autorización e integridad, concesión temporal/revocación de acceso restringido. No se permite publicación externa desde S05.

SLA: worker cada 60 s, lotes de hasta 50 casos, bloqueo de agregado, alertas deduplicadas y registro de incumplimiento persistente, seguimiento crítico por ventana de 24 h y escalación si falta acuse. Acusar no satisface SLA ni cambia estado. Correos genéricos únicamente para supervisores sintéticos autorizados; sin cobertura operativa real. Consultar [runbook SLA](docs/runbooks/sla.md) y [seguridad S05](docs/security/sprint5.md).

**Bloqueo conocido de imágenes:** GitHub Actions S04 falló al descargar `minio/mc`. Antes de arrancar, verificar imágenes con `docker compose pull minio storage-init`; si no están disponibles, configurar `MINIO_SERVER_IMAGE` y `MINIO_CLIENT_IMAGE` en `.env` con imágenes compatibles, verificadas y aprobadas por el equipo (preferir digest). No se selecciona un mirror de terceros sin revisión. Mantener los volúmenes existentes y no reemplazar almacenamiento sin validar compatibilidad.

## API, persistencia y seguridad

44 operaciones del contrato tienen código (26 anteriores + 18 S05). Health fuera del contrato. El OpenAPI y catálogo de permisos se preservan byte a byte: las 100 operaciones siguen siendo el contrato objetivo. La migración aditiva `202612150005_intake` agrega `complaint_status_history`, `complaint_risks.clear_reason` y triggers de historia/adjuntos. S05 agrega `202612150006_operations`: historial de representación, revocación de grants y funciones de SLA/alertas. Las cinco anteriores son inmutables. 48 modelos Prisma, 22 enums. El alta consume una sola sesión dentro de la transacción con clasificación, objetivos SLA, auditoría e idempotencia; agrega evento outbox `complaint.received` (handler de registro, no envío de email) y alerta persistente cuando corresponde. S05 incorpora recálculo conservador, detección periódica y alertas persistentes; la cobertura humana institucional sigue pendiente. No promete atención inmediata.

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
docker compose run --rm --no-deps migrate bash -c 'psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/intake.sql -f packages/database/tests/operations.sql'
```

No existe lockfile auténtico: generar en entorno con registro npm y revisar. Validaciones efectivas y pendientes: [docs/VALIDACION.md](docs/VALIDACION.md), [evidencia TAP](docs/evidence/sprint5-node-tests.tap). [Backlog actualizado](docs/backlog/estado-sprint5.md). No marcar Done ni operar en producción hasta superar gates y aprobar las políticas institucionales. Próximo S06: comunicaciones y aprobaciones.

# Worker persistente — operación local/test

Outbox y auditoría en la transacción de sesión; dispatch toma eventos pendientes con `FOR UPDATE SKIP LOCKED`, inserta jobs por dedupeKey único y marca dispatched solo con job vinculado. Claim atómico, lease 2 minutos, UUID de fencing y contador de intentos. Reaper vuelve a PENDIENTE o FALLIDO si agotó intentos, con backoff exponencial acotado 5–900 s. Finish solo acepta lease vigente y token coincidente; registro de intento y transición son atómicos. En pérdida de lease se registra error ambiguo, no se garantiza que el proveedor no haya recibido el correo. El correo SMTP sandbox usa Message-ID estable, pero puede duplicarse si se cae después del envío y antes del commit; no hay exactamente una vez. Jobs desconocidos/payload inválido terminan FALLIDO. Solo dos handlers: `identity.session.created` (sin efecto externo) y `notification.generic` (mail sintético a example.invalid, plantilla fija). No entrega OTP real, no ingiere adjuntos, no calcula SLA aún. Secretos de jobs expirados de futuras fases requieren política específica; este sprint no crea esos secretos.

```mermaid
flowchart TD
 A[Commit dominio + auditoría + outbox] --> B[Dispatch atómico]
 B --> C[Job pendiente]
 C --> D[Claim + lease + token]
 D --> E[Handler registrado]
 E -->|Éxito + token vigente| F[Completado]
 E -->|Error recuperable| G[Backoff]
 G --> C
 D -->|Lease vencido| H[Reaper]
 H -->|Intentos disponibles| G
 H -->|Agotados| I[Fallido]
 E -->|Error permanente o agotado| I
```

## Inspeccionar cola (DB migrator local, no PII)

```bash
docker compose run --rm --no-deps migrate bash -c 'psql "$MIGRATION_DATABASE_URL" -X -c "SELECT status,count(*) FROM jobs GROUP BY status" -c "SELECT count(*) AS undispatched FROM outbox_events WHERE dispatched_at IS NULL"'
```

Alternativa segura de consulta SQL en psql: `SELECT id,kind,attempts,max_attempts,last_error_code FROM jobs WHERE status='FALLIDO';`. No consultar payload ni volcar toda la base. Verificar logs `docker compose logs --tail=100 worker`, health `docker compose exec worker node -e 'fetch("http://127.0.0.1:3001/health/ready").then(r=>console.log(r.status))'`, y Mailpit. Si hay caída SMTP local, restablecer Mailpit y esperar backoff. Un terminal FALLIDO requiere revisión humana; no reencolar automáticamente, no resetear contador, evaluar si el proveedor ya recibió el mensaje. Para retry manual de un job genérico sintético y luego de aprobación local: usar transacción migrator que incremente max_attempts, status PENDIENTE, available_at=now() con filtro id, kind, status FALLIDO y error recuperable; mantener contador/dedupe y no modificar payload. No reintentar payload inválido. Auditar operación manual en un entorno real (no hay endpoint de administración aún). La prueba de integración se ejecuta con worker detenido y base efímera; CI borra su volumen. No publicar Mailpit ni el Keycloak de demo.

-- Ejemplo de claim atómico; ejecutar y COMMIT antes de invocar un proveedor externo.
-- Un proceso reaper debe recuperar leases vencidos, respetar max_attempts y purgar secretos.
WITH picked AS (
  SELECT id FROM jobs WHERE status='PENDIENTE' AND available_at <= now() AND attempts < max_attempts
  ORDER BY available_at,id LIMIT 20 FOR UPDATE SKIP LOCKED
)
UPDATE jobs j SET status='EJECUTANDO',attempts=j.attempts+1,lease_until=now()+interval '2 minutes',lease_token=gen_random_uuid()
FROM picked WHERE j.id=picked.id RETURNING j.id,j.kind,j.lease_token,j.attempts;
-- Al confirmar: WHERE id=:id AND status='EJECUTANDO' AND lease_token=:token.
-- No registrar en logs payload, secret_cipher ni identificadores de contacto.

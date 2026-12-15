# Runbook SLA y alertas S05

El worker ejecuta `nexo_sla_tick()` cada 60 segundos, máximo 50 reclamos por iteración, usando `FOR UPDATE SKIP LOCKED`. Detecta vencidos, registra eventos y alerta persistente única; seguimiento crítico por ventana de 24 h, escalamiento único por alerta sin acuse vencida. No cambia estado del reclamo ni satisface objetivos por acuse. La cobertura humana y el plazo provisional de acuse (1 h en alertas periódicas) necesitan aprobación.

Outbox `sla.alert.created` lleva ID de alerta. Job verifica lease y fencing, enruta correo genérico a supervisores sintéticos autorizados de la sede. Sin destinatario, revisar alertas del backoffice y ámbitos; no hay promesa de entrega o atención. No usar correo clínico. La entrega SMTP sigue siendo at-least-once.

Diagnóstico local: `docker compose logs --tail=100 worker`, revisar healthcheck y estado de jobs, alertas sin acuse y antigüedad de objetivos con cuenta de mantenimiento autorizada. No borrar historial ni resetear leases manualmente mientras worker está activo. Recuperación automática del lease y reintentos existentes. Escalaciones operativas reales, métricas y prueba de carga quedan pendientes. Validar con `packages/database/tests/operations.sql` en PostgreSQL descartable.

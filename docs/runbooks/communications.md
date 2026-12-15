# Runbook — Comunicaciones y publicación S06 (solo local/test)

1. Respaldar fixtures y volúmenes antes del upgrade; mantener claves de S05. Validar disponibilidad/procedencia de imágenes storage. Arrancar Compose, verificar migrator, API, worker, realm. No editar migraciones históricas ni usar db push.
2. Abrir caso sintético EN_GESTION; nota privada, aviso predefinido y borrador. Comprobar que aviso no cumple SLA. Autoriza únicamente destinatario verificado; para representante, evidencia y grant vigente con RESPUESTA_CLINICA.
3. Supervisor distinto del autor con scopes vigentes revisa versión exacta. Rechazo, revocación o cambio material exige nueva aprobación o borrador. Si 403/409, recargar versión, verificar permisos y checklist; no editar manualmente DB ni reutilizar una clave de idempotencia para payload nuevo.
4. Publicar una vez. Verificar RESPONDIDO, primera respuesta met_at, incumplimientos conservados, Outbox y auditoría. Resolución sigue pendiente. Consultar portal con OTP del contacto; nota privada ausente. Probar revocación de representante y comprobar ocultación posterior.
5. Mailpit debe recibir solo notificación genérica a example.invalid. Si job falla, inspeccionar estado/lease y contador de intentos, no editar tokens ni forzar entrega, aplicar runbook del worker. El registro de envío no certifica lectura. Ante fallos de transacción verificar que no hay respuesta parcialmente publicada; conservar historial.
6. Ejecutar tests de README y CI, incluyendo communications.sql con rollback. No utilizar PII real; no habilitar producción.

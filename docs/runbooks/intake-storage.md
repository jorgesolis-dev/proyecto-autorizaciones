# Runbook: promoción de adjuntos S04 (local/test)

Un archivo escaneado queda en `nexo-clean/preflight/<id>`. Alta: valida sesión, estado, firma, hash y tamaño; copia bytes a `nexo-clean/case/<complaintId>/<attachmentId>` y cambia la referencia SQL en la misma transacción del reclamo. Preflight expira a dos días, quarantine a uno. `case/` no tiene lifecycle de expiración. API solo recibe Put/Get en prefijos previstos; no Delete en bucket limpio. Worker conserva sus grants de escaneo.

## Fallos
- Si el objeto temporal falta o es corrupto, 503, rollback de los registros del alta; no se acepta la evidencia. Puede reintentarse la misma clave mientras la sesión esté vigente. Si el caso se confirmó pero se perdió respuesta, el replay retorna el comprobante antes de promover de nuevo.
- Si la copia termina y la transacción falla, queda un objeto privado no referenciado. No se borra dentro de un catch, porque un resultado de COMMIT incierto podría ocultar un commit exitoso. El prefijo `case/` nunca expira automáticamente.
- Operación autorizada local: inventariar `case/` con una cuenta de mantenimiento, contrastar con `attachments.storage_key` y sus `complaint_id`; comprobar referencia, SHA-256 y existencia. No leer contenido innecesario. Confirmar que no hay transacción en curso y revalidar en otra ventana tras periodo de gracia; registrar decisión y preservar backup. Solo después de política de retención y autorización institucional puede eliminarse un huérfano confirmado. Esta versión no automatiza esa eliminación ni garantiza limpieza ante caídas. La cuenta API no tiene privilegio de borrado.
- Si falta un objeto referenciado, bloquear descarga (503), conservar registro y restaurar desde backup autorizado; no cambiar `scan_status` a LIMPIO manualmente. En investigación, distinguir error temporal del storage de discrepancia de integridad.

## Upgrade
Conservar los volúmenes y las claves existentes. Reejecutar `minio-init` y verificar que la política API incluye Get en `nexo-clean/preflight/*` y Get/Put en `nexo-clean/case/*`; no conceder List global ni anonimato. Revisar que la regla de lifecycle del bucket limpio solo filtra `preflight/`. Probar acceso negativo y recuperación con datos sintéticos. Validación real pendiente.

# ADR-008 — Gate P0 y recuperación de infraestructura
Estado: candidato, no aprobado para producción. Base S07 ef724e974b7cd77626afe78de27dc426c4c2e53d.

- S07 CI 49569779068: TS2345 por unión de cursor requerido/ausente en trece consultas y pull MinIO denegado. Tipar el objeto anchor como propiedades opcionales sin alterar los filtros ABAC, orden, firma ni tamaño.
- MinIO CE es source-only y los repositorios fueron archivados. Server upstream release 2025-10-15 (9e49d5e7a648f00e26f2246f4dc28e6b07f8c84a), cliente release 2025-08-13 (7394ce0dd2a80935aded936b09fa12cbb3cb8096). Fuentes: https://github.com/minio/minio/releases/tag/RELEASE.2025-10-15T17-29-55Z y https://github.com/minio/mc/releases/tag/RELEASE.2025-08-13T08-35-41Z. Construir desde esos commits, comprobar git HEAD, go mod verify y registrar IDs/labels. No afirmar disponibilidad de imágenes ni digests verificados antes de build. Base Go/Debian por tag; fijación de digests, SBOM, escaneo, AGPL y alternativa mantenida requieren revisión antes de piloto.
- CI separa BD limpia y upgrade desde S06 (fixture persistido antes de aplicar S07), prueba SQL e idempotencia con PostgreSQL real; la integración completa conserva Keycloak, SMTP, ClamAV y permisos S3. Restauración temporal de BD compara hashes y permisos; restauración de objetos compara bytes en bucket nuevo. No es backup consistente de todos los servicios ni PITR, ni certifica RPO/RTO. No retener dumps o publicar claves.
- Mantener 59 operaciones P0 y ocho migraciones. Ningún cambio P1. No marcar Done sin CI verde y aceptación institucional.

### v0.8.1

CI 49572902900 falló en resolución de Babel. Se fija provisionalmente core 7.28.5 (rama 7 compatible con Vite), sin forzar helpers fuera del rango del core. Resolver una sola vez, instalar desde lock congelado y auditar; no aceptar versiones vulnerables por conveniencia. El job storage verifica build, ACL e integridad/restore de fixtures aunque npm falle. Limpieza condicionada a la existencia de .env; claves aleatorias para OIDC/receipt en CI. No cambia el contrato, migraciones ni política de autorización.

### v0.8.2

Se conserva el lock auténtico v0.8.1 como evidencia y semilla, no como lock actual; los manifiestos cambian por auditoría. Overrides acotados al padre cuando es posible, con versiones candidatas según rangos corregidos de la auditoría. deepmerge-ts y Faker cambian de major: validar Prisma y Redocly antes de aprobar. Sin excluir CVEs ni rebajar severidad. Compose run usa `--pull never` con las imágenes ya construidas; la construcción fue aprobada en v0.8.1, ACL/restore aún no. Gitleaks activo sin allowlist global. No P1.

### v0.8.3

CI 49575981086 aprobó build, Gitleaks, PostgreSQL, MinIO ACL/restore, worker y ClamAV; audit JSON devolvió 1 con 0 altas/críticas y 42 hallazgos menores, E2E bloqueado por Ubuntu 26.04. Promover el lock exacto autenticado por digest del artefacto, exigir frozen también en Docker. Mantener el umbral high/critical de Q02 mediante evaluación fail-closed del informe completo; conservar todos los hallazgos para triage, no introducir allowlist ni omitir severidades. Fijar runner integration a Ubuntu 24.04 compatible con Playwright 1.55.1. Mantener restauración tras fallo de navegador si stack arrancó. No aprobar P0 ni avanzar P1 hasta verificar el nuevo CI, los escenarios restantes y la aceptación institucional.

### v0.8.4

CI v0.8.3 aprobó los cinco jobs terminados (resolve, quality, storage, BD clean/upgrade); integration sigue en ejecución en la consulta. No modificar tests de navegador ante fallos no observados. Conservar lock y política de auditoría, documentar el triage residual sin excepciones. Extender el restore sintético de PostgreSQL a inventario, conteos, fingerprints SHA-256 de todas las tablas públicas, permisos efectivos de tabla/columna y secuencias, sin volcar datos al log. La comparación no reemplaza backup coordinado, PITR ni validación de funciones, roles globales, Keycloak y claves. El nuevo ensayo queda pendiente de CI. No P1.

### v0.8.5

Los fallos E2E v0.8.3 confirman configuración OTP incompleta y lectura de existencia de paciente en trigger invoker. Explicitamos HmacSHA1 (coherente con prueba TOTP de seis dígitos) y concedemos solo SELECT(complaint_id), sin exponer cifrados, sin cambiar migraciones históricas ni elevar el rol. Una prueba SQL ejecuta las restricciones diferidas bajo nexo_api. El realm existente no se reimporta automáticamente: configuración administrativa local autorizada, sin borrar volúmenes. Runtime: candidato separado de las dependencias principales, resolución y auditoría auténticas antes de promocionar. No forzar majors de SDK. Gate cerrado.

### v0.8.6

Promover exclusivamente el patch y lock auténticos del candidato 49587593666 (artefacto 16905030012), validado por build/tests/auditoría. No resolver de nuevo ni forzar los cambios mayores de storage. El CI principal debe confirmar integración y E2E con la nueva resolución antes de aprobar P0.

### v0.8.7

Ambos CI v0.8.5/v0.8.6 terminaron 13/14 E2E. Alta concurrente, terceros, crítico y restauración aprobados. La espera del encabezado institucional falla después de TOTP; el log no permite determinar la etapa del rechazo. En Keycloak 26.8.2, `basic` incorpora mappers para sub y auth_time; se añade al cliente que solo declaraba acr (referencia upstream: https://github.com/keycloak/keycloak/blob/26.8.2/services/src/main/java/org/keycloak/protocol/oidc/OIDCLoginProtocolFactory.java#L566-L576). Preservar ACR 2, issuer/audience, firma, PKCE, nonce, expiración y revocación. Log por etapas fijas sin datos de autenticación; E2E exige callback 302 y segundo login fresco tras revocación. No considerar éxito hasta CI; cambiar realms existentes exclusivamente mediante administración autorizada.

Storage: explorar major stream-json 3.6.0 y fast-xml-parser 5.12.1 solo en checkout de workflow aislado. Rechazar nuevos IDs o hallazgos residuales en ambos paquetes; probar SDK mediante flujos HTTP reales, no solo curl; verificar ACL, ClamAV y restore. El lock principal no cambia. No promover automáticamente. Sin P1.

### v0.8.8

CI 49593121706 confirmó callback inicial OIDC y sesión, pero revisión concurrente 200/500 con PostgreSQL 40001. Prisma 7 puede encapsular SQLSTATE en meta.driverAdapterError.cause; reconocer solo rollback explícito y reiniciar RepeatableRead completo (máximo tres intentos), devolver 503 al agotarse. Mantener RBAC, ABAC, CSRF, versión e idempotencia. No reejecutar automáticamente carga interna tras iniciar su acción externa. Regresión real fuerza snapshot obsoleto mediante actualización concurrente y SELECT FOR UPDATE. No afirmar que logout/reautenticación pasaron.

Candidato storage 49593121507 rechazado: 30 avisos y nuevo 1242820 (GHSA-jj87-hc4r-jwfw); compatibilidad omitida. Reintentar exclusivamente en candidato con stream-json 3.7.0 según rango corregido https://osv.dev/vulnerability/GHSA-jj87-hc4r-jwfw, mantener fast-xml-parser 5.12.1. No modificar lock principal ni omitir gates.

### v0.8.9

CI principal v0.8.8 49598702438 success, 14/14 E2E y reautenticación real, ambos escenarios de BD y restore aprobados. Candidato API 49598702106: patch vacío, lock idéntico, no promover nada. Candidato storage 49598702038: auditoría cumple 29 avisos, sin nuevos, pero arranque API exited (1) sin logs de causa; no promover. Stream-json 3.x pasó a ESM y MinIO SDK 8.0.5 declara 1.x: incompatibilidad posible, no constatada. Alternativa candidata exclusivamente en checkout CI: SDK S3 oficial (https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/s3/), resolución exacta en CI, endpoint interno fijo, path style, credenciales explícitas, checksum SHA-256 y límite de bytes. Mantener servidor, políticas, adaptador y lock de main; no enviar datos a AWS. Requerir importación de módulo real, auditoría sin nuevos avisos, E2E completo, ACL, ClamAV y restore antes de considerar promoción. Agregar diagnóstico antes de destruir stack. Ampliar axe/reflow a landing autenticado sin quitar pruebas existentes. El éxito técnico de v0.8.8 no reemplaza aceptación institucional ni seguridad/recuperación coordinada.

### v0.8.10

Promover únicamente los cambios del artefacto 16913824814 del CI 49613563729 asociado al commit 7275006c8932a7be6737da2f0812193e61d89e07. SDK S3 3.1190.0 probado contra MinIO privado, sin migración de objetos ni cambios de endpoint/buckets. Lock auténtico, no resolver nuevamente. Ambos pipelines aprobaron 14 E2E; el candidato eliminó cinco avisos sin introducir otros. Cambiar workflow aislado a verificación del SDK promovido con instalación frozen, gate de auditoría, importación, stack, ACL, ClamAV, E2E y restore. Se conserva el template histórico del candidato como evidencia, no como fuente activa. El CI principal mantiene la evaluación estricta de storage. No se aprueba P0 ni producción por esta promoción: faltan riesgos residuales, cobertura especializada, accesibilidad completa, recuperación coordinada y aceptación institucional.

### v0.8.11

CI 49622508895 y verificación S3 49622508830 aprobaron con el lock promovido. No cambiar dependencias sin un candidato verificado. Restauración coordinada parcial: detener portal, backoffice, API y worker en CI descartable, restaurar BD en nueva base con manifest de metadatos de adjuntos limpios vinculados, restaurar bucket limpio privado separado y contrastar tamaño/SHA-256 de cada referencia. Rechazar manifiesto vacío, rutas inválidas, objeto ausente o bytes distintos. No exportar claves, dumps o datos reales; no equivale a PITR, recuperación de Keycloak/claves/cuarentena o arranque restaurado. Ampliar pruebas autenticadas axe/reflow y teclado a bandeja/detalle y denegación especializada tras cambio de sensibilidad. No P1.

Primer lote aislado CLI (19 avisos objetivo): Hono/Valibot/mysql2 dentro de major; comprobar resolución, auditoría, migraciones clean/upgrade, E2E y restore coordinado. No promover sin evidencia real.

### v0.8.12

Los tres pipelines v0.8.11 fallaron en la misma aserción de ancho de documento en detalle a 320 px (13/14 E2E). No se identifica por log el nodo responsable. Limitar anchos intrínsecos y permitir wrap en el detalle sin `overflow-x:hidden` de página, mantener controles accesibles, aserción de reflow y axe. Diagnóstico únicamente de geometría y etiquetas, no texto ni datos del caso. Separar restauración coordinada del resultado E2E cuando el stack esté sano y se haya intentado la prueba; el fallo anterior permanece visible y la restauración falla si faltan adjuntos vinculados. El candidato CLI elimina 19 avisos y aprueba SQL, pero falla E2E y no alcanza restore. Repetir exactamente el patch y el lock autenticados por SHA-256; no promover ni volver a resolver automáticamente. Los 29 avisos vigentes siguen pendientes de reducción/aceptación. No P1.

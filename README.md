# Nexo Salud — Sprint 8 / Gate P0

**v0.8.12-local**. Base GitHub `main` en `3c0e313b94b766d54916d35cee8e2817516014ac` (v0.8.11). Alcance Q01–Q03; sin nuevas funciones P1. **Exclusivamente datos sintéticos en local/test.** No es un MVP terminado; siguen pendientes los gates de integración S01–S07. Reglas permanentes en [AGENTS.md](AGENTS.md).

## Iniciar (Docker Compose v2 + Internet)

```bash
git clone https://github.com/jorgesolis-dev/proyecto-autorizaciones.git
cd proyecto-autorizaciones
cp .env.example .env
# Generar dos claves independientes, copiar a OIDC_SESSION_KEY y RECEIPT_KEY:
openssl rand -hex 32
openssl rand -hex 32
docker compose build --pull minio storage-init
docker compose up -d --build --wait --wait-timeout 600
docker compose ps
```

Portal http://localhost:5173 · Backoffice http://localhost:5174 · Keycloak http://keycloak.localhost:8080 · Mailpit http://127.0.0.1:8025. PostgreSQL loopback 5432. API/worker/MinIO/ClamAV sin puertos al host. Mantener host/puertos previstos; cookies Secure en loopback dependen del navegador. No reducir flags, no exponer servicios; no versionar `.env`. Las firmas antivirus necesitan Internet en primera carga.

Para actualizar desde S06 con volúmenes existentes, conservar claves y contraseñas locales vigentes; respaldar PostgreSQL y storage (solo sintético), actualizar `main` con `git pull --ff-only origin main`, ejecutar `docker compose up -d --build --wait --wait-timeout 600`. Comprobar que migrator y storage-init terminaron exitosamente; revisar historial y datos. No ejecutar `prisma db push`, ni modificar las migraciones publicadas. `docker compose down` conserva volúmenes, `down -v` los destruye: únicamente fixtures descartables.

## Portal externo

1. Registrar: email ficticio `demo@example.invalid`, OTP recibido en Mailpit. No existe código fijo. OTP válido 10 min, 5 intentos; reenvío 60 s, límite 10 solicitudes/contacto/día. Sesiones registro/seguimiento separadas de 30 min.
2. Opcional: subir PDF/JPEG/PNG sintético (5 total, 10 MiB c/u), seleccionar tipo, esperar LIMPIO. Rechazados y errores no se asocian. No cargar datos reales.
3. Completar reclamante, relación, paciente ficticio si corresponde, sede/servicio/categoría, fecha, descripción, riesgo actual y privacidad. Revisar y confirmar. El comprobante contiene número aleatorio de 16 caracteres, fecha, estado y aviso urgente sin PII. En envío incierto reintentar el mismo request y clave en la pantalla abierta; no se mantiene PII en localStorage. Si se recarga y pierde el comprobante, la sesión consumida impide otro alta; recuperación asistida posterior pendiente.
4. Seguimiento: usar número y mismo correo, solicitar otro OTP (respetar 60 s), consultar estado y timeline. No retorna descripción, datos de paciente, notas internas ni riesgos. Si es un tercero sin representación vigente, solo estado y fecha pública. Los adjuntos sensibles y datos internos siguen ocultos incluso con OTP. Una respuesta institucional aprobada específicamente para el destinatario se muestra solo si fue publicada con autorización y la representación sigue vigente. Adjuntos autorizados y LIMPIO se sirven por API, sin URLs de storage. El portal muestra avisos genéricos y solo respuestas publicadas autorizadas (S06); la representación debe seguir vigente. El fixture histórico `DEMOAAAA234567AB` / `persona@example.invalid` continúa disponible en ambiente fresco.

## Backoffice

Se mantienen login OIDC, TOTP y sesiones de S02. Usuarios y contraseñas sintéticos documentados en `docs/README_SPRINT3.md`. Operador consulta casos normales de su sede, inicia revisión, clasifica y marca riesgos; las mutaciones solo en EN_REVISION y requieren versión esperada, CSRF e idempotencia. El historial conserva clasificaciones previas y retiros de riesgos. Reducir prioridad o sensibilidad exige supervisor; riesgo actual fuerza CRITICA y no puede retirarse en S04. El supervisor ficticio cuenta con Calidad y Clínica solo para sede DEMO; otros scopes requieren aprovisionamiento institucional. Marcar riesgo puede retirar el acceso al actor al siguiente GET. El administrador no tiene acceso implícito. Las listas filtran antes de paginar. La UI muestra las primeras 25 clasificaciones/riesgos; API soporta cursor.

## Gestión operativa S05

En el detalle, abrir Operaciones. El operador/supervisor deriva con área activa de la misma sede, motivo, plazo futuro y responsable opcional. El responsable de área acepta/rechaza; una cola sin responsable se asigna al aceptar. Un informe de investigación es interno; para devolver se requiere informe. La devolución vuelve a EN_REVISION. La reasignación finaliza la anterior, conserva historial e incrementa dos versiones. Los campos de área/usuario/adjunto en UI usan UUID (catálogos administrativos aún pendientes); consultar IDs sintéticos con psql local autorizado, no con cuentas de aplicación. Ninguna acción satisface automáticamente primera respuesta o resolución.

Representación: supervisor con capacidad explícita y grants vigentes Calidad, Legal y Privacidad; evidencia RESTRINGIDA de representación limpia, vinculada y accesible al revisor. Decisión motivada, alcance limitado, caducidad y revocación. No habilita automáticamente datos clínicos ni el envío de respuestas: S06 exige autorización de destinatario y de la versión concreta. Adjuntos internos PDF/JPEG/PNG: cuarentena, escaneo asíncrono, descarga con autorización e integridad, concesión temporal/revocación de acceso restringido. No se permite publicación externa desde S05.

SLA: worker cada 60 s, lotes de hasta 50 casos, bloqueo de agregado, alertas deduplicadas y registro de incumplimiento persistente, seguimiento crítico por ventana de 24 h y escalación si falta acuse. Acusar no satisface SLA ni cambia estado. Correos genéricos únicamente para supervisores sintéticos autorizados; sin cobertura operativa real. Consultar [runbook SLA](docs/runbooks/sla.md) y [seguridad S05](docs/security/sprint5.md).

**Gate de almacenamiento S08:** Compose construye MinIO y mc desde commits oficiales fijados. No usar `docker compose pull minio storage-init`. La construcción y el ensayo sintético ACL/restore aprobaron en CI v0.8.3; la revisión de vulnerabilidades/licencias y la recuperación coordinada siguen pendientes. Mantener los volúmenes existentes; probar primero en un entorno sintético desechable. Ver [ADR-008](docs/adr/008-p0-gate.md).

## Comunicaciones y respuesta institucional S06

En el detalle del reclamo, abrir Comunicaciones y respuestas. Las notas privadas guardan sensibilidad y scopes históricos; no se publican ni se copian automáticamente. Avisos operativos: seleccionar una de dos plantillas genéricas, no satisfacen SLA. Redactar texto plano para el destinatario autorizado, sin datos de terceros ni registros clínicos. Cada guardado crea una versión nueva con hash SHA-256 y nueva revisión material. En EN_GESTION, seleccionar la versión vigente y consultar checklist. Para casos críticos o sensibles y riesgos activos se exigen las especialidades correspondientes; el supervisor sintético solo tiene los grants sembrados. Autor y revisor deben ser distintos. La última decisión por scope es la válida; rechazo, cambio de revisión o modificación de permisos invalida la aprobación. La UI presenta decisiones históricas, no certifica grants vivos; la API y PostgreSQL vuelven a validarlos.

Publicar exige EN_GESTION, la última versión vigente, destinatario verificado (paciente o representación vigente con RESPUESTA_CLINICA), hash íntegro y todas las aprobaciones exigibles. En una única transacción: marca de publicación, aviso público genérico, primera respuesta SLA, RESPONDIDO, auditoría, idempotencia y Outbox. Si el objetivo venció, se conserva/registra el incumplimiento. No cierra el caso ni satisface resolución. En un retorno anterior a EN_REVISION, se requiere nueva derivación aceptada para volver a EN_GESTION, y nueva versión tras cambios materiales. La proyección externa solo devuelve la versión con marca S06 y autorización vigente; no cambia reglas de descarga de adjuntos. Los correos se envían después, sin texto de respuesta, números de reclamo ni datos clínicos. Solo dominios sintéticos example.invalid.

Política provisional: permitir mostrar la respuesta institucional aprobada de un caso sensible al destinatario autorizado, sin exponer ninguna otra información sensible. La aprobación del contenido para ese destinatario es responsabilidad humana; no es un DLP automático ni autoriza datos reales. Mantener revisión institucional pendiente. Ver [seguridad S06](docs/security/sprint6.md), [ADR](docs/adr/006-communications.md) y [runbook](docs/runbooks/communications.md).

## Resolución y cierre S07

En el detalle del reclamo abrir **Resolución y cierre**. Tras publicar una respuesta autorizada y alcanzar RESPONDIDO, seleccionar esa versión, completar tipo RESUELTO o NO_CORRESPONDE, causa, resolución y acciones. Cada nueva propuesta inmutable incrementa revisión material; no reescribe la respuesta publicada. Revisión especializada separada por scope y propuesta, con autor distinto, autorización vigente y última decisión APROBADA. La API revalida todo, incluyendo sede y versión esperada. Confirmar cierre explícitamente: resolución, asignación finalizada, objetivos SLA, estado CERRADO, auditoría, idempotencia y Outbox se registran en una transacción. Los correos de prueba son genéricos y asíncronos. No se acepta cierre excepcional, SIN_RESPUESTA, DERIVADO_LEGAL ni DUPLICADO como propuesta hasta política aprobada. Para casos simples no admitidos en EN_REVISION, usar rechazo motivado, opcionalmente enlazar UUID de reclamo visible, distinto, no rechazado ni duplicado, de la misma sede. No se rechazan casos sensibles, críticos o con riesgos activos. El reclamante ve NO_ADMITIDO o CERRADO, no causa interna ni vínculo duplicado. No reabrir ni alterar fechas terminales. Revocaciones de acceso y acuses pueden seguir incrementando versión sin cambiar hechos terminales.

Resolución SLA: completar RESOLUCION al cerrar, conservar incumplimientos, cancelar seguimiento pendiente (no simular que se cumplió). Rechazo cancela obligaciones pendientes sin marcarlas cumplidas. Histórico persistido; visualización completa de objetivos cancelados y supervisión de alertas terminales son pendientes. Ver [ADR](docs/adr/007-closure.md) y [runbook](docs/runbooks/closure.md).

## API, persistencia y seguridad

59 operaciones del contrato tienen código (53 anteriores + 6 S07). Health fuera del contrato. El OpenAPI conserva las 100 operaciones; S06 agrega `PublicComplaint.notices` opcional y restringe el DTO de aviso a plantillas no sustantivas. El catálogo de permisos permanece idéntico. La migración aditiva `202612150005_intake` agrega `complaint_status_history`, `complaint_risks.clear_reason` y triggers de historia/adjuntos. S05 agrega `202612150006_operations`: historial de representación, revocación de grants y funciones de SLA/alertas. S06 agrega `202612150007_communications`: snapshots de sensibilidad y scopes, epoch de autorización y marca de publicación; triggers y funciones de finalización SLA y notificación. S07 agrega `202612150008_closure`: snapshots de cierre, guards de aprobación/resolución, finalización de SLA y Outbox terminal. Las siete migraciones anteriores son inmutables. 48 modelos Prisma, 22 enums. El alta consume una sola sesión dentro de la transacción con clasificación, objetivos SLA, auditoría e idempotencia; agrega evento outbox `complaint.received` (handler de registro, no envío de email) y alerta persistente cuando corresponde. S05 incorpora recálculo conservador, detección periódica y alertas persistentes; la cobertura humana institucional sigue pendiente. No promete atención inmediata.

Los adjuntos limpios se copian desde `preflight/` a `case/<id>/<attachmentId>` con verificación de integridad. La transacción PostgreSQL solo vincula objetos copiados; no existe transacción distribuida. Los temporales conservan lifecycle previo. Objetos permanentes huérfanos ante rollback requieren reconciliación administrada, no borrado automático. Ver [seguridad S04](docs/security/sprint4.md), [runbook de storage](docs/runbooks/intake-storage.md) y [ADR](docs/adr/004-intake.md).

## Pruebas

```bash
corepack enable
pnpm install --frozen-lockfile
pnpm check:static
pnpm check:ci
status=0; pnpm audit --audit-level high --json > dependency-audit.json || status=$?
node scripts/check-audit.mjs dependency-audit.json "$status"
pnpm exec playwright install chromium
pnpm test:e2e # Compose y realm frescos
docker compose run --rm --no-deps migrate bash -c 'psql "$MIGRATION_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f packages/database/tests/intake.sql -f packages/database/tests/operations.sql -f packages/database/tests/communications.sql -f packages/database/tests/closure.sql'
```

Lock auténtico v0.8.2 promovido a `pnpm-lock.yaml` sin modificaciones de bytes; los manifiestos mantienen las mismas dependencias y overrides. Validaciones efectivas y pendientes: [docs/VALIDACION.md](docs/VALIDACION.md), [evidencia TAP S08](docs/evidence/sprint8-node-tests.tap). [Backlog actualizado](docs/backlog/estado-sprint8.md). No marcar Done ni operar en producción hasta superar gates y aprobar las políticas institucionales.

## Gate P0 — S08

Consultar [VALIDACION](docs/VALIDACION.md) y [estado Q01–Q03](docs/backlog/estado-sprint8.md). CI ejecuta un job de BD independiente (limpio y upgrade S06), restauración de BD y objetos, E2E y axe. CI valida el lockfile versionado en modo frozen; no se permite resolver dependencias nuevas silenciosamente. No avanzar a P1 ni producción mientras existan gates sin aprobar.

### Estabilización v0.8.1

CI S08 falló resolviendo Babel antes de compilar. Se fija temporalmente `@babel/core@7.28.5`; un job resuelve un único lock candidato, y calidad/BD/integración instalan con `--frozen-lockfile` desde ese artefacto. El job storage es independiente de npm. No se aprueba el gate hasta verificar el lock, la auditoría y todas las integraciones. Ver [validación](docs/VALIDACION.md).

### Estabilización v0.8.2

CI v0.8.1 confirmó build, tests, migraciones limpia/upgrade y restore de PostgreSQL. MinIO se construyó desde las fuentes fijadas; el comando `compose run --no-build` falló antes de inicializar buckets. Se reemplaza por `--pull never` después de construir las imágenes. Se ajustan dependencias directas y overrides acotados según la auditoría (incluidos dos saltos mayores transitivos que requieren verificar compatibilidad). El lock auténtico anterior se conserva como evidencia y semilla, no como lock vigente. Revisar el nuevo artefacto, auditoría, ACL, restore de objetos y E2E. Gitleaks sigue activo; se eliminan el placeholder de RECEIPT_KEY, el valor literal de idempotencia sintético y la representación de hashes confundida con claves. Gate P0 cerrado, P1 bloqueado.

### Estabilización v0.8.3

CI v0.8.2 (49575981086): compilación, tests, BD limpia/upgrade, MinIO ACL/restore, Gitleaks, worker y ClamAV real aprobados. E2E no se inició: Playwright 1.55.1 no soporta Ubuntu 26.04. El job integration se fija en ubuntu-24.04. El audit JSON auténtico contiene 5 low, 37 moderate, 0 high y 0 critical; pnpm devolvió 1. Se valida el informe completo contra el umbral preexistente high/critical, sin ocultar severidades ni ignorar fallos de red o formato; riesgo residual pendiente de triage y aprobación. Lockfile recuperado sin cambiar dependencias, Docker y CI solo frozen. Gate P0 cerrado; no P1.

### Estabilización v0.8.4

CI v0.8.3 (49583121807): resolve, quality, storage y ambos jobs de BD aprobados; integration todavía en ejecución al consultar. Lock idéntico; no se modifican dependencias. Se amplía el ensayo de recuperación a todas las tablas públicas, permisos efectivos de tabla/columna y estado de secuencias. Ver [validación](docs/VALIDACION.md) y [triage de dependencias](docs/security/p0-residual-v083.md). Gate cerrado; no P1.

### Estabilización v0.8.5

CI v0.8.3: 11/14 E2E aprobadas; tres fallos confirmados (algoritmo TOTP ausente y permisos de `affected_patients`). CI v0.8.4 aprobó restauración de 49 tablas y ACL en ambos escenarios; integración aún sin conclusión al revisar. Configuración explícita TOTP HmacSHA1, 6 dígitos, 30 s, ventana 1; mantiene MFA. El import de Keycloak solo aplica a un realm nuevo: para un realm sintético existente, un administrador autorizado debe configurar esa misma política desde la consola administrativa, sin borrar volúmenes ni reinicializar TOTP. Reejecutar bootstrap para aplicar el permiso limitado a `affected_patients.complaint_id`; nunca otorgar lectura de cifrados. La prueba SQL usa el rol real de API bajo transacción y rollback. CI valida todo nuevamente.

Runtime: workflow separado `runtime-candidate.yml` prepara versiones candidatas de Nest, file-type e ip-address, resuelve lock auténtico y ejecuta build/tests/audit. No promociona dependencias automáticamente; el lock principal permanece intacto. Storage (stream-json/fast-xml-parser) requiere análisis de compatibilidad del SDK por cambios mayores. Ver [triage](docs/security/p0-residual-v083.md). No P1, ni producción, ni datos reales.

### Estabilización v0.8.6

CI v0.8.5: calidad, storage y ambas rutas SQL aprobadas; integración pendiente en la consulta. Candidato runtime 49587593666: build/tests/auditoría aprobados; se promueve el lock auténtico y el diff verificado (Nest 11.1.18, file-type 21.3.2, ip-address 10.7.4 y transitivas resueltas). 34 avisos residuales, 0 high/critical; repetir P0 completo. No se modifican flujos ni migraciones. Gate cerrado, sin P1. Ver [validación](docs/VALIDACION.md).

## Estabilización v0.8.7

CI v0.8.5 y v0.8.6 finalizaron con 13/14 E2E aprobadas: alta concurrente, terceros/caso crítico, OTP externo, aislamiento y tres controles axe/reflow anónimos aprobados. Falló sesión institucional luego de enrolar TOTP. Keycloak 26.8.2 asigna `sub` y `auth_time` en el scope `basic`; el cliente sintético solo declaraba `acr`. Se agrega `basic` conservando `acr`, ACR 2, PKCE y todas las validaciones de firma, claims y sesión; el CI debe confirmar causalidad y resultado. Diagnóstico server-side con etapa fija e identificador de correlación; no registrar valores de claims, códigos, secretos o tokens. En realm existente, un administrador autorizado debe asignar el scope default `basic` al cliente nexo-bff, preservando `acr` y MFA (la importación no sobreescribe realms existentes); no borrar volúmenes. Verificar enrolamiento y reautenticación real.

Se mantiene el lock vigente de v0.8.6, con 34 avisos (0 altos/críticos, 29 moderados, 5 bajos). Nuevo workflow aislado `storage-candidate.yml`: resolver overrides acotados a MinIO para stream-json 3.6.0 y fast-xml-parser 5.12.1, probar compilación, auditoría, ACL, ClamAV, flujos de recepción/alta y restore. Son candidatos mayores, no remediaciones confirmadas; nunca promover automáticamente ni modificar el lock sin revisión del artefacto auténtico y CI P0 completo. Q01–Q03 In Progress, P0 cerrado, P1 y producción bloqueados.

## Estabilización v0.8.8

CI v0.8.7: 13/14 E2E; callback inicial OIDC, sesión segura y lectura autorizada alcanzados, pero revisión concurrente devolvió 200/500 (conflicto de serialización). Reautenticación TOTP no alcanzada. Se reconocen SQLSTATE de rollback y errores estructurados del adaptador Prisma; se reinicia la transacción completa RepeatableRead, máximo tres intentos. Si se agota el retry se retorna 503, sin detalles internos. Carga interna de adjuntos no se repite automáticamente tras iniciar la acción. Regresión real PostgreSQL preparada en ambas rutas DB. No se relajan MFA, autorización ni idempotencia.

Candidato storage 49593121507 rechazado: 30 avisos, nuevo GHSA-jj87-hc4r-jwfw (stream-json 3.6.0); no hubo compatibilidad real. Nuevo candidato aislado con stream-json 3.7.0 y fast-xml-parser 5.12.1, mismo gate sin nuevos avisos y pruebas reales. Lock principal intacto, 34 avisos (0 altos/críticos). P0 cerrado; P1 y producción bloqueados.

## Estabilización v0.8.9

CI v0.8.8 49598702438: 6/6 jobs y 14/14 E2E aprobados, incluida segunda autenticación TOTP, revocación y revisión concurrente; regresión PostgreSQL real y restore de 49 tablas aprobados en ambas rutas. Es evidencia técnica, no aceptación institucional. Candidato API 49598702106 sin diff y con lock idéntico, 34 avisos residuales. Candidato storage 49598702038 aprobó auditoría (29 avisos, ninguno nuevo), pero API terminó con código 1 antes de ejecutar pruebas reales: no promover. Se prepara un candidato aislado alternativo con SDK S3 oficial, endpoint privado y credenciales locales explícitos, límite de bytes y checksum SHA-256 en carga; resuelve una versión exacta en CI, prueba importación real, auditoría, 14 E2E, ACL, ClamAV y restore; captura diagnóstico de arranque antes de limpiar. No usa AWS remoto ni cambia el adaptador/lock principal. Agregar axe/reflow de pantalla institucional autenticada al escenario existente. Gate P0 cerrado: quedan compatibilidad storage, riesgo residual, accesibilidad completa, recuperación coordinada y aceptación institucional. No P1 ni producción.

## Estabilización v0.8.10 — promoción S3 verificada

CI v0.8.9 [49613563678](https://github.com/jorgesolis-dev/proyecto-autorizaciones/actions/runs/49613563678) aprobó 6/6 jobs y 14/14 E2E, incluido axe/reflow de pantalla institucional autenticada. Candidato S3 [49613563729](https://github.com/jorgesolis-dev/proyecto-autorizaciones/actions/runs/49613563729) aprobó compilación, importación, auditoría, arranque, ACL, ClamAV, 14/14 E2E y restore. Se promueve `@aws-sdk/client-s3@3.1190.0` y el adaptador ReceiptStorage del artefacto 16913824814; lock auténtico sin nueva resolución. MinIO sigue siendo el servidor privado local, mismos buckets, claves y credenciales. No se envían objetos a AWS. Auditoría: 29 avisos (25 moderados, 4 bajos, 0 altos/críticos), cinco eliminados sin nuevos IDs. El workflow anterior pasa a verificar el SDK fijado, sin regenerar dependencias; quality mantiene el gate de almacenamiento. Ver [evidencia](docs/evidence/v0.8.10/s3-promotion.json).

Gate P0 cerrado: faltan cobertura especializada de P0, accesibilidad manual y de pantallas restantes, evaluación de avisos residuales, imágenes/licencias, recuperación coordinada, PITR/RPO/RTO y aceptación institucional. No P1 ni producción. El incremento requiere su propio CI.

## Cierre P0 v0.8.11

CI v0.8.10 y verificación S3 aprobados (14/14 E2E cada uno). Se amplían pruebas de bandeja/detalle autenticados y denegación especializada; ensayo de restauración coordinada BD/objetos limpios solo en CI aislado. Ver [backlog](docs/backlog/estado-sprint8.md) y [riesgos residuales](docs/security/p0-residual-v0810.md). No P1 ni producción.

## Estabilización P0 v0.8.12

Los tres CI v0.8.11 finalizaron 13/14 E2E; el fallo común es reflow del detalle autenticado a 320 px, no un fallo de SDK ni del CLI demostrado. Se limita el ancho intrínseco de contenedores, controles y leyendas; se permite envolver encabezados e identificadores sin ocultar contenido. La prueba conserva el límite de ancho y axe, con diagnóstico geométrico sanitizado. El restore coordinado se ejecuta tras intento de E2E sobre stack sano aunque falle el navegador, y rechaza ausencia de fixtures. Candidato CLI 49626437931: 10 avisos (8 moderados, 2 bajos), sin nuevos ni altos/críticos; migraciones reales aprobadas, E2E fallido. Se conserva su patch auténtico y se repite la resolución exacta en checkout aislado; lock principal sin cambios. Ver evidencia `docs/evidence/v0.8.11/ci-review.json`. Gate P0 cerrado; sin P1 ni producción.

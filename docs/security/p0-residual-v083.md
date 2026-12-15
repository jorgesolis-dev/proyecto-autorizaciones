# Triage de dependencias P0 — CI v0.8.3

Fuente: [run 49583121807](https://github.com/jorgesolis-dev/proyecto-autorizaciones/actions/runs/49583121807), [artefacto audit 16901706324](https://github.com/jorgesolis-dev/proyecto-autorizaciones/actions/runs/49583121807/artifacts/16901706324). ZIP verificado por SHA-256; resumen de los 42 avisos en [audit-summary.json](../evidence/v0.8.3/audit-summary.json). El umbral vigente (0 high/critical) aprobó; quedan 37 moderados y 5 bajos. No existe aceptación institucional de estos riesgos.

Priorización preliminar por ruta observada, no análisis de explotabilidad ni prueba de ausencia de exposición. Versiones mínimas candidatas según el informe, no disponibilidad verificada ni recomendación de forzar overrides incompatibles.

| Grupo | Paquete | Avisos | Mínimo candidato según audit | Acción |
|---|---|---:|---|---|
| Runtime API | file-type | 2 M | 21.3.2 | Validar Nest y detección de archivos |
| Runtime API | @nestjs/core | 1 M | 11.1.18 | Actualizar familia Nest coherentemente |
| Runtime API | ip-address | 5 M | 10.7.4 | Verificar rate limit y validación IPv4/IPv6 |
| Runtime storage | stream-json | 3 M | 3.6.0 | Verificar SDK MinIO y parsing acotado |
| Runtime storage | fast-xml-parser | 1 M / 1 B | 5.12.1 | Verificar SDK y ACL/restore |
| CLI/migración Prisma | hono | 15 M / 2 B | 4.13.16 | Revisar dependencia Prisma y rutas reales |
| CLI/migración Prisma | @hono/node-server | 4 M | 2.1.3 | Major; preferir actualización compatible de Prisma |
| CLI/migración Prisma | valibot | 1 M | 1.4.2 | Verificar generación y migración |
| CLI/migración Prisma | mysql2 | 1 M | 3.23.1 | Revisar presencia y uso real |
| Build/tooling | turbo | 1 M / 1 B | 2.9.14 | Revalidar pipeline y caché |
| Build/tooling | @babel/core | 1 B | 7.29.6 | Evitar regresión de resolución de helpers |
| Build/tooling | minimatch | 2 M | 11.0.8 | Major; validar ESLint y Node |
| Build/tooling | glob | 1 M | 14.0.6 | Major; validar Redocly y Node |

M: moderado; B: bajo. Total 42. Los grupos CLI/build no implican que sus paquetes estén excluidos de las imágenes o que no sean explotables. Priorizar los 13 avisos de runtime API/storage (12 moderados y 1 bajo). Mantener lock auténtico sin cambios en esta entrega; actualizar en incrementos pequeños, resolver un nuevo lock, probar compilación, migraciones, seguridad y E2E, auditar nuevamente. Revisar SBOM, digests, imágenes y licencias, incluidos Go y MinIO CE; riesgo residual y excepciones solo mediante decisión institucional documentada.

## Acción v0.8.5

El CI v0.8.4 conserva 0 high/critical y 42 avisos. Primer lote candidato: Nest 11.1.18 de forma coherente, file-type 21.3.2 limitado al padre Nest e ip-address 10.7.4 limitado a express-rate-limit (8 avisos de runtime API). `runtime-candidate.yml` genera lock real, compila, prueba y audita en checkout aislado; el resultado no modifica main automáticamente ni supone que los avisos se hayan eliminado. Verificar versiones/resolución y revisar diff de lock antes de promoción, luego ejecutar CI P0 completo. Segundo lote: los 5 avisos de almacenamiento requieren evaluar compatibilidad MinIO con stream-json 3.x y fast-xml-parser 5.x; no forzar cambios de major sobre el SDK sin pruebas. No hay excepción institucional aprobada.

## Acción v0.8.6

Candidato 49587593666 aprobado en instalación/build/tests/auditoría: 34 avisos (29 M, 5 B), 0 altas/críticas. Los ocho avisos API ya no aparecen y no hay IDs nuevos respecto del audit v0.8.3. Se promueve el lock exacto; E2E e integración con el lock nuevo aún pendientes. Los cinco avisos storage y los 29 tooling/migración siguen abiertos. Consultar [comparación de avisos](../evidence/v0.8.6/runtime-candidate-review.json).

## Acción v0.8.7

CI v0.8.6 confirmó 34 avisos (29 M, 5 B), cero altas/críticas. Se prepara candidato con `minio>stream-json` 3.6.0 y `minio>fast-xml-parser` 5.12.1; ambos cambios de major respecto del árbol del SDK. No se considera compatible por resolver npm o compilar. La auditoría exige ausencia de avisos de ambos paquetes y ausencia de nuevos IDs frente al informe auténtico v0.8.6. El workflow prueba ClamAV real, ACL, flujo HTTP de recepción/alta con SDK y restore. Si falla, conservar versiones vigentes y estudiar una versión compatible del SDK o adaptar el almacenamiento; no desactivar controles. El lockfile principal y los 34 avisos pendientes no cambian en v0.8.7.

## Acción v0.8.8

CI v0.8.7 confirma 34 avisos vigentes (29 moderados, 5 bajos, 0 altos/críticos). El candidato 49593121507 compiló pero falló audit: 30 (26 moderados, 4 bajos), nuevo 1242820 en stream-json 3.6.0; SDK E2E/ACL/restore no ejecutados. Rechazado sin promoción. Artefacto 16903704424, digest verificado SHA-256 7b8b8a1acaf7e70ce3a5273a599fa1c5b67dcf9893f38dbf3fd492e313e4df9a. El aviso GHSA-jj87-hc4r-jwfw indica rango corregido >=3.7.0 (https://osv.dev/vulnerability/GHSA-jj87-hc4r-jwfw). Nuevo candidato stream-json 3.7.0; conservar todas las pruebas y cero nuevos avisos. No declarar compatibilidad antes de ejecutarlas.

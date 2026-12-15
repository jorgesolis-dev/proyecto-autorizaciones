# Seguridad residual — P0 v0.8.10

Fuente: [CI 49622508895](https://github.com/jorgesolis-dev/proyecto-autorizaciones/actions/runs/49622508895), artefacto 16919475767; SHA-256 verificado e inventario de versiones/rutas/rangos en [ci-review.json](../evidence/v0.8.10/ci-review.json). 29 avisos: 25 moderados, 4 bajos, 0 altos/críticos; sin avisos de storage identificados ni nuevas detecciones Gitleaks. No es aceptación del riesgo.

| Prioridad | Grupo | Avisos | Acción candidata |
|---|---|---:|---|
| 1 | Prisma CLI: hono, @hono/node-server, valibot, mysql2 | 23 | Hono 4.13.16 y valibot 1.4.2; mysql2 3.23.1. node-server 2.1.3 es major, evaluar actualización coherente de Prisma. |
| 2 | Build: turbo, Babel, minimatch, glob | 6 | Resolver turbo >=2.9.14 y Babel >=7.29.6 con lock real (vigilar helpers); minimatch >=11.0.8 y glob >=14.0.6 requieren comprobar compatibilidad de ESLint/Redocly. |

Rangos según el informe, no disponibilidad o compatibilidad certificada. Verificar exposición efectiva en imágenes y SBOM (incluyendo herramientas de migración, dependencias Go, imágenes base, licencias y MinIO CE), no inferir ausencia de exposición por ser CLI. Probar cada lote aislado, revisar diff y audit sin nuevos avisos, migraciones clean/upgrade y E2E antes de promover. No se altera lockfile en v0.8.11. No aceptar riesgos sin responsable institucional.

Primer lote candidato aislado: Hono, Valibot y mysql2 (19 avisos objetivo), con resolución auténtica, auditoría sin IDs nuevos, build, BD clean/upgrade, E2E y restore coordinado. Workflow `tooling-candidate.yml` no modifica main ni promociona automáticamente. Quedan fuera node-server major y herramientas de build. La disponibilidad de versiones y compatibilidad se comprobarán en CI.

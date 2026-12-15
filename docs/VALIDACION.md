# Validación efectiva — Sprint 8 / v0.8.0

Base GitHub ef724e974b7cd77626afe78de27dc426c4c2e53d; árbol 0ab90af6da169af0cd730bc1500214299eb32767, 200 archivos. ZIP S07 reconstruyó el mismo árbol Git. Se preservan AGENTS.md, OpenAPI y ocho migraciones históricas.

## CI S07 observado (no supuesto)
Run https://github.com/jorgesolis-dev/proyecto-autorizaciones/actions/runs/49569779068: failure. Instalación exitosa. Quality job 152631858587: TS2345 en trece findMany de assignments, closure, communications, evidence y operational-sla por unión del objeto cursor. Integration job 152631857986: pull access denied para minio/minio:RELEASE.2025-04-22T22-12-26Z; SQL, worker, ClamAV y navegador no ejecutados. Se tipó anchor con propiedades opcionales y se reemplazó el pull por build de fuentes oficiales fijadas; falta confirmación integral.

## Gate preparado, no aprobado
- CI BD independiente de MinIO: migrate deploy, seed, ocho suites SQL, test concurrente de idempotencia, reinstalación y restore en BD temporal. Matrix clean/upgrade S06 a S07 con fixture preservado.
- CI integración: build de imágenes, comprobación de IDs y revisiones, arranque del stack, suites SQL/worker/ClamAV y navegador; nuevo control de aislamiento anónimo, concurrencia HTTP, reflow y axe. Restore de objetos limpios en bucket nuevo, comparación de contenido, limpieza.
- El entorno local carece de Docker, PostgreSQL y pnpm; npm ping devuelve EAI_AGAIN. No hay lockfile auténtico; CI conserva candidato generado para revisión. No se certifican build integral, ejecución de migraciones, E2E, accesibilidad, seguridad real, restauración ni RPO/RTO. No se añade P1 ni se habilita producción.

## Ejecución local efectiva
- Node 22.16.0: `node --test packages/config/tests/*.test.mjs packages/backend/tests/*.test.mjs`: **69/69 PASS, 0 fallos, 0 skips**. Evidencia compacta: `docs/evidence/sprint8-node-tests.tap`. Primera ejecución del arnés local: 65 aprobadas y 2 módulos fallaron al importar una transpilación CommonJS en ESM; se corrigió el arnés para emitir ES2022 y se repitió la suite completa.
- TypeScript global 5.8.3: compilación estricta de config y siete módulos puros de backend; complaint-policy transpilado como ESM sin resolver el tipo Prisma. Transpilación sintáctica de 54 TS/TSX, 0 errores. No sustituye el typecheck con dependencias.
- `python scripts/check_sources.py`: 100 operaciones, 1479 referencias, 44 tablas baseline, 48 modelos, 22 enums y 10 workspaces. Ocho migraciones históricas, AGENTS.md y OpenAPI idénticos al árbol base. 11 manifiestos v0.8.0; 12 filas S08 In Progress; sintaxis YAML y shell correcta. Matriz de política nueva: 2880 escenarios; evaluador de predicados, no PostgreSQL.
- No se ejecutó SQL real, navegador, escaneo de imágenes/dependencias, restore ni UAT; scripts y CI listos para intentarlo en un runner. El gate P0 permanece cerrado y P1 bloqueado.

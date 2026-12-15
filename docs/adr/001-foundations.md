# ADR-001 — Fundaciones de implementación
Estado: propuesta implementada en código, validación de ejecución pendiente.
- Mantener NestJS modular, React/Vite y Prisma 7 + adapter pg; dos frontends y worker separado.
- PostgreSQL 17 local; baseline original intacto, migración aditiva F07. Prisma generator cambia solamente ubicación/ESM y nuevos campos.
- Docker Compose solo loopback, image local única, migrator separado de API/worker/audit. Runtime concede exclusivamente lectura de catálogos; no aplica plantilla amplia del modelo anterior.
- OIDC, OTP, ABAC y ejecución de outbox quedan en S02 y siguientes. No crear rutas inseguras ni bypass de login. El worker expone health, no ejecuta jobs.
- Cliente tipado se genera desde OpenAPI 3.1; el contrato de producto contiene 100 operaciones objetivo, no 100 endpoints implementados. Health está fuera del contrato de negocio.
- UI base usa CSS propio y tokens originales en lugar de instalar Tailwind/shadcn en esta entrega. Los componentes mantienen API reutilizable. Migración a la biblioteca definitiva queda sujeta a revisión de F05.
- Versiones directas seleccionadas, lockfile no generado por falta de registro npm. Gate: generar, revisar, auditar y versionar pnpm-lock.yaml antes de declarar instalación reproducible.

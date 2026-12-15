# Seguridad e identidad — S02

## Límites y decisiones

Se conserva el contrato OpenAPI 3.1 y la arquitectura. La sesión se limita a 15 minutos de inactividad y 8 horas máximas, los desafíos OIDC a 5 minutos. Valores sujetos a aprobación. PostgreSQL contiene usuarios/roles, no credenciales Keycloak. Realm `nexo`, cliente confidencial `nexo-bff`, redirect exacto, direct access grants e implicit deshabilitados. Password + LoA2/TOTP con ACR mínimo 2; ACR y frescura son comprobados en ID token firmado mediante JOSE. La API solo admite issuer configurado y JWKS del backchannel local, audiencia, algoritmo RS256, nonce, exp, iat, auth_time, azp. La cookie temporal vincula state al navegador; DELETE condicional consume el desafío antes del token exchange. El verifier y nonce se derivan por HMAC con dominios separados; no se persisten códigos ni tokens OIDC. Los hashes de sesión son SHA256 de tokens CSPRNG de 256 bits. CSRF se deriva de token y session id con HMAC; validación constante y Origin fijo para logout. Cookie __Host-internal, Secure, HttpOnly, SameSite=Lax, Path=/, sin Domain. El BFF no usa los roles del token para otorgar privilegios. El logout es local, no logout global del IdP; prompt=login exige nuevo ingreso. Backchannel logout y revocación iniciada en el IdP requieren extensión antes del piloto.

```mermaid
sequenceDiagram
 participant B as Navegador
 participant A as API BFF
 participant K as Keycloak
 participant P as PostgreSQL
 B->>A: GET login
 A->>P: INSERT hashes state/browser, TTL
 A-->>B: cookie temporal + 302 PKCE/nonce/ACR2
 B->>K: contraseña + TOTP
 K-->>B: redirect code+state
 B->>A: callback + cookie
 A->>P: DELETE condicional (único uso)
 A->>K: token exchange, JWKS
 A->>A: firma, issuer, aud, nonce, ACR, auth_time
 A->>P: transacción usuario activo + sesión + audit + outbox
 A-->>B: cookie opaca + redirect fijo
 B->>A: GET session
 A->>P: validar expiración, revocación, authzVersion y ámbitos
 A-->>B: DTO InternalSession + CSRF
 B->>A: POST logout + CSRF
 A->>P: revocar + audit en una transacción
 A-->>B: 204 y expirar cookie
```

## RBAC/ABAC

Roles de DB por usuario, capacidades por rol (no mezclar permiso de rol con ámbito de otro), ámbitos explícitos, áreas activas, grants de especialidad por sede. ADMIN no obtiene casos aun si se le agrega por error un permiso de caso; AUDITOR solo lectura de dominio. Operador/supervisor/auditor requieren sede; AREA requiere asignación operativa actual del área. Sensibilidad no conocida deniega. Cualquier riesgo activo requiere CALIDAD y, si aplica, CLINICA, LEGAL, PRIVACIDAD o RRHH. No autoaprobar. `complaintReadWhere` produce predicado Prisma para aplicar antes de count/cursor/take, no se integra aún a A05 ni se prueba contra DB con casos en este sprint. Los permisos de caso/adjunto permanecen cerrados por falta de endpoints y grants SQL. `canAccess` es política conceptual para comandos futuros; los consumidores deben derivar clasificación/riesgo/estado y autor del recurso desde DB, no del DTO de cliente. La política institucional de operador por sede y especialidades es conservadora y requiere aprobación.

Triggers incrementan `authz_version` con cambios de usuario, rol, permisos, sede, área y reviewer grants. Cada solicitud autenticada evalúa versión y permisos reales en snapshot Repeatable Read; una petición que ya comenzó puede observar el snapshot anterior a una revocación concurrente. No se afirma revocación de requests ya en curso. Antes de comandos sensibles, se debe acordar estrategia de bloqueo/revalidación y testear concurrencia con S03–S07. Inactividad se refresca al consultar sesión, no mediante polling permanente. Lecturas de sesión auditadas, sin detalles clínicos. Eventos de auditoría append-only protegidos por trigger del baseline y por privilegios; no son inviolables frente al dueño/superusuario. No se registra token, OTP, email ni payload clínico en logs. Login denegado y autorización denegada conocida se auditan; todavía no se registra toda solicitud anónima inválida ni todos los accesos futuros.

## Gate

Solo `local/test`; HTTP loopback y red Docker confiable, credenciales y realm sintéticos. TLS, cookies en host real separado, secret manager, verificación de imágenes/dependencias, rate limiting distribuido, retención/purga, revocación IdP, monitor de alertas, test de aislamiento y revisión independiente obligatorios antes de producción. No hay certificación normativa ni WCAG. No se ejecutó Keycloak; verificar import de flows, mapper ACR, subject y enrolamiento en el gate. Los cambios de rol se prueban con SQL preparado y tests de lógica ejecutados; no confundir esos niveles.

Referencias consultadas: https://www.keycloak.org/docs/latest/server_admin/ (step-up/ACR, OTP y scopes); https://www.keycloak.org/server/hostname (hostname/backchannel); https://github.com/panva/jose (JWT/JWKS). Versiones nuevas propuestas fijadas en manifiestos: Keycloak 26.8.2, jose 6.3.1, Nodemailer 10.6.7, Mailpit v1.31.3; instalación/digests/auditoría no verificados aquí.

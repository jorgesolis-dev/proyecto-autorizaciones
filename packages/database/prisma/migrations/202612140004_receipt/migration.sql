-- Additive Sprint 3. Never persist OTP plaintext; delivery envelope is short-lived.
ALTER TABLE verification_challenges ADD COLUMN delivery_cipher bytea;
CREATE TABLE otp_requests (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 scope_hash bytea NOT NULL,
 created_at timestamptz(6) NOT NULL DEFAULT now()
);
CREATE INDEX otp_requests_scope_time ON otp_requests(scope_hash,created_at);
CREATE INDEX otp_requests_time ON otp_requests(created_at);

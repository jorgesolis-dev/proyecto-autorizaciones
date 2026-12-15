REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, nexo_api,nexo_worker,nexo_audit;
GRANT SELECT ON sites,services,categories,areas,users,roles,permissions,role_permissions,user_roles,user_area_memberships,user_site_scopes,reviewer_grants TO nexo_api;
GRANT SELECT,INSERT ON sessions TO nexo_api;
GRANT UPDATE (idle_expires_at,revoked_at) ON sessions TO nexo_api;
GRANT SELECT,INSERT,DELETE ON oidc_transactions TO nexo_api;
GRANT INSERT ON audit_events,outbox_events TO nexo_api;
-- Prisma create returns rows; audit/outbox use raw INSERT or createMany, not SELECT.
GRANT SELECT ON outbox_events TO nexo_worker;
GRANT UPDATE (dispatched_at) ON outbox_events TO nexo_worker;
GRANT SELECT,INSERT ON jobs TO nexo_worker;
GRANT UPDATE (status,available_at,lease_until,lease_token,attempts,last_error_code,secret_cipher,secret_expires_at) ON jobs TO nexo_worker;
GRANT SELECT,INSERT ON notification_attempts TO nexo_worker;
GRANT SELECT ON audit_events TO nexo_audit;
REVOKE CREATE ON SCHEMA public FROM nexo_api,nexo_worker,nexo_audit;
-- Sprint 3: authorized projections, OTP and quarantine. No UPDATE to original event/claimant.
GRANT SELECT ON complaints,classifications,assignments,complaint_risks,sla_objectives,complaint_events,attachments,attachment_grants TO nexo_api;
GRANT SELECT (id,complaint_id,full_name,relationship,email_lookup,email_verified_at) ON claimants TO nexo_api;
GRANT UPDATE (status,version,updated_at) ON complaints TO nexo_api;
GRANT SELECT,INSERT ON verification_challenges TO nexo_api;
GRANT UPDATE (attempts,consumed_at,invalidated_at,delivery_cipher) ON verification_challenges TO nexo_api;
GRANT SELECT,INSERT ON otp_requests TO nexo_api;
GRANT INSERT ON attachments TO nexo_api;
GRANT SELECT,INSERT,UPDATE ON idempotency_keys TO nexo_api;
GRANT SELECT ON verification_challenges,attachments TO nexo_worker;
GRANT UPDATE (delivery_cipher) ON verification_challenges TO nexo_worker;
GRANT UPDATE (scan_status,scanned_at) ON attachments TO nexo_worker;
GRANT SELECT,DELETE ON otp_requests TO nexo_worker;
-- Sprint 4: transactionally create aggregates; no mutation of original event or claimant.
GRANT INSERT ON complaints,claimants,affected_patients,complaint_events,representation_grants,classifications,complaint_risks,sla_objectives,sla_events,alerts TO nexo_api;
GRANT SELECT ON representation_grants,sla_policies,business_calendars,calendar_windows,calendar_holidays,response_versions TO nexo_api;
GRANT UPDATE (consumed_complaint_id,consumed_at) ON sessions TO nexo_api;
GRANT UPDATE (complaint_id,storage_key,representation_grant_id,visibility) ON attachments TO nexo_api;
GRANT UPDATE (review_revision) ON complaints TO nexo_api;
GRANT UPDATE (ended_at) ON classifications TO nexo_api;
GRANT UPDATE (cleared_at,cleared_by_id) ON complaint_risks TO nexo_api;
GRANT SELECT,INSERT ON complaint_status_history TO nexo_api;
GRANT UPDATE (clear_reason) ON complaint_risks TO nexo_api;
GRANT UPDATE (superseded_at) ON sla_objectives TO nexo_api;
-- Sprint 5: operational commands; no DELETE or history mutation; worker executes bounded SLA entrypoint.
GRANT INSERT ON assignments,area_reports,attachment_grants TO nexo_api;
GRANT SELECT ON area_reports,alerts,sla_events,representation_decisions TO nexo_api;
GRANT UPDATE (status,accepted_at,assignee_id,ended_at,end_reason) ON assignments TO nexo_api;
GRANT UPDATE (status,scopes,reviewed_by_id,reviewed_at,expires_at,reason) ON representation_grants TO nexo_api;
GRANT UPDATE (revoked_at,revoked_by_id,revocation_reason) ON attachment_grants TO nexo_api;
GRANT UPDATE (acknowledged_at,acknowledged_by_id) ON alerts TO nexo_api;
GRANT EXECUTE ON FUNCTION nexo_sla_tick() TO nexo_worker;
GRANT EXECUTE ON FUNCTION nexo_route_alert(uuid,uuid,uuid) TO nexo_worker;

-- Sprint 6: notes, notices, versions and approvals; historical content immutable.
GRANT SELECT,INSERT ON internal_notes,public_messages,approvals TO nexo_api;
GRANT INSERT ON response_versions TO nexo_api;
GRANT UPDATE (published_at,published_by_id) ON response_versions TO nexo_api;
GRANT EXECUTE ON FUNCTION nexo_complete_first_response(uuid) TO nexo_api;
GRANT EXECUTE ON FUNCTION nexo_s6_notification_contact(uuid,uuid) TO nexo_worker;

-- Sprint 7: immutable closure snapshots and resolutions; no direct SLA writes.
GRANT SELECT,INSERT ON closure_proposals,resolutions TO nexo_api;
GRANT UPDATE (closed_at,rejected_at,rejection_reason,duplicate_of_id) ON complaints TO nexo_api;
GRANT EXECUTE ON FUNCTION nexo_s7_finish_sla(uuid,uuid,timestamptz,complaint_status) TO nexo_api;
GRANT EXECUTE ON FUNCTION nexo_s7_notification_contact(uuid,uuid) TO nexo_worker;

-- P0: the deferred complaint_children trigger checks existence by complaint_id.
-- Permit that predicate only, never the encrypted patient identity or document.
REVOKE SELECT (id,full_name_cipher,document_cipher,created_at) ON affected_patients FROM nexo_api;
GRANT SELECT (complaint_id) ON affected_patients TO nexo_api;

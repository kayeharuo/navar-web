-- One-off data purge: permanently delete every record of the mall "Starmall Talisay".
--
-- Deletes: every inquiry and mall named exactly "Starmall Talisay", and every row that belongs to
-- them in any table (messages, activity, notes, quotes, floors, onboarding, payment requests,
-- notifications, ...), their owner admin accounts and Supabase logins, and the audit log and
-- email log entries about them. This cannot be undone.
--
-- Run the whole file in the Supabase SQL Editor. It is one transaction: if any step fails,
-- nothing is deleted. Each deletion is listed as a NOTICE.
BEGIN;

-- Deletes rows of p_target whose primary key is in p_ids, after first deleting (recursively)
-- every row in other tables that references them.
CREATE OR REPLACE FUNCTION pg_temp.delete_tree(p_target regclass, p_ids text[], p_depth int DEFAULT 0)
RETURNS void LANGUAGE plpgsql AS $f$
DECLARE r record; v_pk text; v_child_pk text; v_child_ids text[]; n bigint;
BEGIN
 IF p_ids IS NULL OR cardinality(p_ids) = 0 THEN RETURN; END IF;
 IF p_depth > 8 THEN RAISE EXCEPTION 'Reference chain too deep at %. Nothing was deleted.', p_target; END IF;
 FOR r IN
  SELECT c.conrelid::regclass AS child, a.attname AS col
  FROM pg_constraint c
  JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
  WHERE c.contype = 'f' AND c.confrelid = p_target AND cardinality(c.conkey) = 1 AND c.conrelid <> p_target
 LOOP
  -- Recurse into the child's own dependants when it has a single-column primary key.
  SELECT a.attname INTO v_child_pk
  FROM pg_index i JOIN pg_attribute a ON a.attrelid = i.indrelid AND a.attnum = i.indkey[0]
  WHERE i.indrelid = r.child AND i.indisprimary AND i.indnatts = 1;
  IF v_child_pk IS NOT NULL THEN
   EXECUTE format('SELECT array_agg(%I::text) FROM %s WHERE %I::text = ANY($1)', v_child_pk, r.child, r.col) INTO v_child_ids USING p_ids;
   PERFORM pg_temp.delete_tree(r.child, v_child_ids, p_depth + 1);
  END IF;
  EXECUTE format('DELETE FROM %s WHERE %I::text = ANY($1)', r.child, r.col) USING p_ids;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n > 0 THEN RAISE NOTICE 'Deleted % row(s) from %', n, r.child; END IF;
 END LOOP;
 -- Rows that reference others in the same table (for example quote revisions) are deleted in the
 -- same statement, which satisfies those references without editing protected rows.
 SELECT a.attname INTO v_pk
 FROM pg_index i JOIN pg_attribute a ON a.attrelid = i.indrelid AND a.attnum = i.indkey[0]
 WHERE i.indrelid = p_target AND i.indisprimary AND i.indnatts = 1;
 EXECUTE format('DELETE FROM %s WHERE %I::text = ANY($1)', p_target, v_pk) USING p_ids;
 GET DIAGNOSTICS n = ROW_COUNT;
 IF n > 0 THEN RAISE NOTICE 'Deleted % row(s) from %', n, p_target; END IF;
END $f$;

DO $$
DECLARE
 v_name constant text := 'Starmall Talisay';
 v_inquiries bigint[];
 v_malls bigint[];
 v_emails text[];
 v_admins bigint[];
 v_users uuid[];
 v_messages text[];
 n bigint;
BEGIN
 SELECT coalesce(array_agg(inquiry_id), '{}'), coalesce(array_agg(DISTINCT lower(inquiry_contact_email)), '{}')
  INTO v_inquiries, v_emails FROM public.inquiry WHERE inquiry_mall_name = v_name;
 SELECT coalesce(array_agg(mall_id), '{}') INTO v_malls FROM public.mall WHERE mall_name = v_name;
 SELECT coalesce(array_agg(mall_id), '{}') INTO v_malls FROM (
  SELECT unnest(v_malls) AS mall_id UNION SELECT mall_id FROM public.inquiry WHERE inquiry_id = ANY(v_inquiries) AND mall_id IS NOT NULL) m;
 IF cardinality(v_inquiries) = 0 AND cardinality(v_malls) = 0 THEN RAISE EXCEPTION 'No Starmall Talisay records found. Nothing was deleted.'; END IF;
 -- Safety: every mall in scope must really be Starmall Talisay.
 IF EXISTS (SELECT 1 FROM public.mall WHERE mall_id = ANY(v_malls) AND mall_name <> v_name) THEN
  RAISE EXCEPTION 'An inquiry named Starmall Talisay is linked to a differently named mall. Nothing was deleted.'; END IF;
 SELECT coalesce(array_agg(admin_id), '{}'), coalesce(array_agg(admin_auth_user_id) FILTER (WHERE admin_auth_user_id IS NOT NULL), '{}')
  INTO v_admins, v_users FROM public.admin WHERE mall_id = ANY(v_malls);
 -- Owner logins created for the inquiry email even if no admin row remains (for example after an earlier undo).
 SELECT coalesce(array_agg(DISTINCT id), '{}') INTO v_users FROM (
  SELECT unnest(v_users) AS id UNION SELECT u.id FROM auth.users u
  WHERE lower(u.email) = ANY(v_emails) AND NOT EXISTS (SELECT 1 FROM public.admin a WHERE a.admin_auth_user_id = u.id AND NOT (a.mall_id = ANY(v_malls)))) x;
 SELECT coalesce(array_agg(i_message_id::text), '{}') INTO v_messages FROM public.inquiry_message WHERE inquiry_id = ANY(v_inquiries);
 RAISE NOTICE 'Purging inquiries %, malls %, admins %, % login(s).', v_inquiries, v_malls, v_admins, cardinality(v_users);

 -- Quote floor snapshots are protected against edits and deletes. Lift that guard only for this
 -- transaction; it is switched back on below (and a failed run rolls the change back too).
 IF EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid = 'public.onboarding_quote_floor'::regclass AND tgname = 'freeze_quote_floor') THEN
  ALTER TABLE public.onboarding_quote_floor DISABLE TRIGGER freeze_quote_floor;
 END IF;

 -- Logs about these records.
 DELETE FROM public.email_log WHERE mall_id = ANY(v_malls) OR lower(email_log_to_email) = ANY(v_emails)
  OR (email_log_source_type = 'inquiry' AND email_log_source_id = ANY(v_messages));
 GET DIAGNOSTICS n = ROW_COUNT; RAISE NOTICE 'Deleted % email log row(s)', n;
 DELETE FROM public.audit_log WHERE mall_id = ANY(v_malls)
  OR (audit_log_target_type = 'inquiry' AND audit_log_target_id = ANY(SELECT unnest(v_inquiries)::text))
  OR (audit_log_target_type IN ('admin','admin_account','mall_admin') AND audit_log_target_id = ANY(SELECT unnest(v_admins)::text))
  OR audit_log_performed_by = ANY(v_admins);
 GET DIAGNOSTICS n = ROW_COUNT; RAISE NOTICE 'Deleted % audit log row(s)', n;

 -- The inquiries and malls, with everything that references them (admins included).
 PERFORM pg_temp.delete_tree('public.inquiry'::regclass, (SELECT array_agg(x::text) FROM unnest(v_inquiries) x));
 PERFORM pg_temp.delete_tree('public.admin'::regclass, (SELECT array_agg(x::text) FROM unnest(v_admins) x));
 PERFORM pg_temp.delete_tree('public.mall'::regclass, (SELECT array_agg(x::text) FROM unnest(v_malls) x));

 IF EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid = 'public.onboarding_quote_floor'::regclass AND tgname = 'freeze_quote_floor') THEN
  ALTER TABLE public.onboarding_quote_floor ENABLE TRIGGER freeze_quote_floor;
 END IF;

 -- Owner logins.
 DELETE FROM auth.users WHERE id = ANY(v_users);
 GET DIAGNOSTICS n = ROW_COUNT; RAISE NOTICE 'Deleted % login(s)', n;
END $$;

-- Result: every count should be 0.
SELECT
 (SELECT count(*) FROM public.inquiry WHERE inquiry_mall_name = 'Starmall Talisay') AS inquiries,
 (SELECT count(*) FROM public.mall WHERE mall_name = 'Starmall Talisay') AS malls;

COMMIT;

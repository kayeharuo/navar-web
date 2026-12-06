BEGIN;
SET LOCAL lock_timeout = '5s';
LOCK TABLE public.analytics_daily_snapshot, public.analytics_hourly_snapshot, public.account_invite IN ACCESS EXCLUSIVE MODE;
DO $$
BEGIN
 IF EXISTS(SELECT 1 FROM public.analytics_daily_snapshot)
 OR EXISTS(SELECT 1 FROM public.analytics_hourly_snapshot)
 OR EXISTS(SELECT 1 FROM public.account_invite) THEN
  RAISE EXCEPTION 'Cleanup aborted: retirement candidates contain records.';
 END IF;
END;
$$;
-- RESTRICT prevents removing dependent objects. No CASCADE.
DROP TABLE public.analytics_daily_snapshot RESTRICT;
DROP TABLE public.analytics_hourly_snapshot RESTRICT;
DROP TABLE public.account_invite RESTRICT;
COMMIT;

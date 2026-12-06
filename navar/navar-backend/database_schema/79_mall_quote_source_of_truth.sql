BEGIN;
LOCK TABLE public.mall,public.mall_onboarding,public.onboarding_quote IN SHARE ROW EXCLUSIVE MODE;

-- Unpriced drafts preserve manually configured capacity without inventing a fee.
ALTER TABLE public.onboarding_quote ALTER COLUMN amount_cent DROP NOT NULL;
ALTER TABLE public.onboarding_quote ADD CONSTRAINT onboarding_quote_priced_before_finalization
 CHECK(status IN ('draft','superseded') OR amount_cent IS NOT NULL);

CREATE FUNCTION app_private.save_mall_quote_capacity(p_mall bigint,p_stores integer,p_tenants integer,p_tier text,p_actor bigint) RETURNS bigint
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE q public.onboarding_quote; qid bigint; previous_id bigint; rate text; floor_inputs jsonb; floor_count integer;
BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.admin WHERE admin_id=p_actor AND admin_role='super_admin' AND admin_account_status='official' AND NOT admin_is_deactivated) THEN RAISE EXCEPTION 'Super Admin access required.' USING ERRCODE='42501';END IF;
 IF p_stores IS NULL OR p_stores<1 OR p_tenants IS NULL OR p_tenants<0 OR p_tenants>p_stores THEN RAISE EXCEPTION 'Enter valid store and tenant counts.';END IF;
 IF p_tier IS NOT NULL AND p_tier NOT IN ('basic','standard','premium') THEN RAISE EXCEPTION 'Invalid preferred tier.';END IF;
 PERFORM 1 FROM public.mall WHERE mall_id=p_mall FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Mall not found.';END IF;
 SELECT quote_id INTO qid FROM public.mall_onboarding WHERE mall_id=p_mall;
 IF qid IS NOT NULL THEN
  SELECT * INTO STRICT q FROM public.onboarding_quote WHERE quote_id=qid FOR UPDATE;
  IF q.mall_id IS DISTINCT FROM p_mall THEN RAISE EXCEPTION 'Onboarding quote belongs to a different mall.';END IF;
  IF q.status<>'draft' OR q.breakdown->>'requiresPricing' IS DISTINCT FROM 'true' THEN
   IF (q.capacity->>'stores')::integer IS DISTINCT FROM p_stores OR (q.capacity->>'tenants')::integer IS DISTINCT FROM p_tenants THEN RAISE EXCEPTION 'Capacity is defined by the linked onboarding quote.';END IF;
   RETURN qid;
  END IF;
 END IF;
 SELECT coalesce(jsonb_agg(jsonb_build_object('floorNum',floor_num,'areaSqm',floor_area_sqm) ORDER BY floor_num),'[]'::jsonb),count(*)::integer
  INTO floor_inputs,floor_count FROM public.floor WHERE mall_id=p_mall;
 IF (SELECT count(*) FROM public.store WHERE mall_id=p_mall AND lower(coalesce(store_status,'')) NOT IN ('inactive','deactivated','removed','closed'))>
  p_stores+coalesce((app_private.mall_establishment_capacity(p_mall)->>'approvedExtraStalls')::integer,0)
 THEN RAISE EXCEPTION 'Capacity cannot be lower than the current total of active stores and stalls.';END IF;
 IF qid IS NOT NULL AND (q.capacity->>'stores')::integer=p_stores AND (q.capacity->>'tenants')::integer=p_tenants
  AND q.raw_inputs->'floors' IS NOT DISTINCT FROM floor_inputs AND coalesce(p_tier,q.preferred_tier) IS NOT DISTINCT FROM q.preferred_tier THEN RETURN qid;END IF;
 previous_id:=qid;
 IF previous_id IS NOT NULL THEN UPDATE public.onboarding_quote SET status='superseded' WHERE quote_id=previous_id;END IF;
 SELECT version INTO STRICT rate FROM public.navar_rate_card WHERE is_current;
  INSERT INTO public.onboarding_quote(revision,previous_quote_id,mall_id,status,raw_inputs,breakdown,rate_version,preferred_tier,amount_cent,capacity,requires_review,created_by)
   VALUES(coalesce(q.revision,0)+1,previous_id,p_mall,'draft',jsonb_build_object('stores',p_stores,'tenants',p_tenants,'floors',floor_inputs),
    jsonb_build_object('requiresPricing',true,'source','mall_management'),rate,coalesce(p_tier,q.preferred_tier),NULL,
    jsonb_build_object('stores',p_stores,'tenants',p_tenants,'floors',floor_count),true,p_actor) RETURNING quote_id INTO qid;
  INSERT INTO public.mall_onboarding(mall_id,quote_id,selected_tier_key)
   VALUES(p_mall,qid,p_tier) ON CONFLICT(mall_id) DO UPDATE SET quote_id=EXCLUDED.quote_id,selected_tier_key=coalesce(EXCLUDED.selected_tier_key,public.mall_onboarding.selected_tier_key);
 RETURN qid;
END $$;
CREATE FUNCTION public.save_mall_quote_capacity(p_mall bigint,p_stores integer,p_tenants integer,p_tier text,p_actor bigint) RETURNS bigint
LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$ SELECT app_private.save_mall_quote_capacity(p_mall,p_stores,p_tenants,p_tier,p_actor) $$;
REVOKE ALL ON FUNCTION app_private.save_mall_quote_capacity(bigint,integer,integer,text,bigint),public.save_mall_quote_capacity(bigint,integer,integer,text,bigint) FROM PUBLIC,anon,authenticated,service_role;
GRANT EXECUTE ON FUNCTION public.save_mall_quote_capacity(bigint,integer,integer,text,bigint) TO service_role;

DO $preserve$
DECLARE m record; actor bigint; qid bigint; snapshot jsonb;
BEGIN
 SELECT admin_id INTO STRICT actor FROM public.admin WHERE admin_role='super_admin' AND admin_account_status='official' AND NOT admin_is_deactivated ORDER BY admin_is_primary DESC,admin_id LIMIT 1;
 SELECT jsonb_agg(jsonb_build_object('mall_id',mall_id,'quoted_store_count',quoted_store_count,'quoted_tenant_count',quoted_tenant_count,'initial_tier_key',initial_tier_key)) INTO snapshot FROM public.mall;
 INSERT INTO public.audit_log(audit_log_module,audit_log_action,audit_log_details,audit_log_performed_at,audit_log_performed_by,audit_log_target_type,audit_log_metadata)
 VALUES('mall_management','mall_quote_normalized','Preserved legacy quote fields before using the linked onboarding quote as source of truth.',now(),actor,'schema',jsonb_build_object('legacyMallFields',snapshot));
 FOR m IN SELECT * FROM public.mall WHERE quoted_store_count IS NOT NULL OR quoted_tenant_count IS NOT NULL LOOP
  qid:=app_private.save_mall_quote_capacity(m.mall_id,m.quoted_store_count,m.quoted_tenant_count,m.initial_tier_key,actor);
 END LOOP;
 INSERT INTO public.mall_onboarding(mall_id,selected_tier_key) SELECT mall_id,initial_tier_key FROM public.mall WHERE initial_tier_key IS NOT NULL
 ON CONFLICT(mall_id) DO UPDATE SET selected_tier_key=coalesce(public.mall_onboarding.selected_tier_key,EXCLUDED.selected_tier_key);
END $preserve$;

CREATE OR REPLACE FUNCTION app_private.mall_establishment_capacity(p_mall bigint) RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 WITH basis AS (
  SELECT m.mall_id,q.quote_id,q.raw_inputs->'floors' quote_floors,(q.capacity->>'stores')::integer stores,
   (q.capacity->>'tenants')::integer tenants,coalesce(q.preferred_tier,o.selected_tier_key) preferred_tier,
   coalesce(q.status='draft' AND q.breakdown->>'requiresPricing'='true',false) editable
  FROM public.mall m LEFT JOIN public.mall_onboarding o USING(mall_id) LEFT JOIN public.onboarding_quote q ON q.quote_id=o.quote_id WHERE m.mall_id=p_mall
 ), extra AS (
  SELECT coalesce(sum((s.inputs->>'quantity')::integer),0)::integer slots FROM public.mall_service_request s JOIN public.stall_expansion e ON e.service_id=s.service_id
  WHERE s.mall_id=p_mall AND s.kind='stall_addon' AND e.status IN ('approved','completed') AND s.status IN ('in_progress','completed')
   AND (((s.quote->>'amount_cent')::bigint=0 AND s.payment_request_id IS NULL) OR EXISTS(SELECT 1 FROM public.contract_payment_request r WHERE r.request_id=s.payment_request_id AND r.status='paid' AND r.fulfilled_at IS NOT NULL AND r.reconciliation_reason IS NULL AND r.amount_cent=(s.quote->>'amount_cent')::bigint))
 ) SELECT jsonb_build_object('storeCount',stores,'tenantCount',tenants,'quoteId',quote_id,'quoteFloors',quote_floors,'preferredTier',preferred_tier,'quoteCapacityEditable',editable,'approvedExtraStalls',slots,'totalCapacity',stores+slots) FROM basis CROSS JOIN extra;
$$;
CREATE OR REPLACE FUNCTION app_private.initial_outlet_limit(p_mall bigint) RETURNS integer
LANGUAGE sql STABLE SET search_path='' AS $$ SELECT (app_private.mall_establishment_capacity(p_mall)->>'storeCount')::integer $$;

-- Keep existing provisioning/payment behavior; stop copying quote values to mall.
DO $functions$
DECLARE target regprocedure; definition text;
BEGIN
 target:=to_regprocedure('public.provision_inquiry_mall(bigint,bigint,uuid,bigint,jsonb)');
 IF target IS NOT NULL THEN
  definition:=pg_get_functiondef(target);
  definition:=replace(definition,'mall_created_at,mall_updated_at,quoted_store_count,quoted_tenant_count)','mall_created_at,mall_updated_at)');
  definition:=replace(definition,',now(),now(),(q.capacity->>''stores'')::integer,(q.capacity->>''tenants'')::integer)',',now(),now())');
  IF definition ILIKE '%quoted_store_count%' OR definition ILIKE '%quoted_tenant_count%' THEN RAISE EXCEPTION 'Provisioning function changed; review its definition before migration.';END IF;
  EXECUTE definition;
 END IF;
 target:=to_regprocedure('public.prepare_subscription_test_mall(bigint,bigint,jsonb,jsonb)');
 IF target IS NOT NULL THEN
  definition:=pg_get_functiondef(target);
  definition:=replace(definition,'SET is_subscription_test=true,quoted_store_count=(p_inputs->>''stores'')::integer,quoted_tenant_count=(p_inputs->>''tenants'')::integer','SET is_subscription_test=true');
  IF definition ILIKE '%quoted_store_count%' OR definition ILIKE '%quoted_tenant_count%' THEN RAISE EXCEPTION 'Preparation function changed; review its definition before migration.';END IF;
  EXECUTE definition;
 END IF;
END $functions$;
ALTER TABLE public.mall DROP COLUMN quoted_store_count,DROP COLUMN quoted_tenant_count,DROP COLUMN initial_tier_key;
NOTIFY pgrst,'reload schema';
COMMIT;

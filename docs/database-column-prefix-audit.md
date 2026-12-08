# Database column prefix audit

Audited NavAR on 29 November 2026 after migration 79. Scope: base tables in `public` and `app_private`; Supabase-managed schemas such as `auth`, `storage` and `realtime` are excluded.

A strict match means a column starts with the full table name followed by an underscore. Foreign keys are classified separately because keeping the referenced key name (for example `mall_id` in `application`) identifies its relationship clearly.

## Summary

- 688 columns do not use the full owning-table prefix.
- 488 are own columns; 200 are foreign-key exceptions.
- 448 own-column exceptions occur in 68 public tables.
- Original abbreviated conventions such as `user_*`, `notif_*`, `s_tier_*`, `navsesh_*` and `app_floor_plan_*` are included in the strict count. These are naming-style differences, not database errors by themselves.
- Other table/column names were audited only. Renaming shared fields requires coordinated changes in mobile and all web clients.

## Mall and quote changes applied

Removed `mall.quoted_store_count`, `mall.quoted_tenant_count` and `mall.initial_tier_key`. The relationship is `mall.mall_id → mall_onboarding.mall_id → mall_onboarding.quote_id → onboarding_quote.quote_id`. Capacity comes from the linked quote; initial tier comes from the quote/onboarding selection. Actual mall metadata such as `mall_floor_count` and `mall_coverage_area` remain on the mall.

The one remaining mall prefix exception is `is_subscription_test`, an existing workflow flag. Its name was reported rather than changed across clients.

Existing counts were preserved before dropping duplicate fields. Robinsons Galleria's 10-store/8-tenant capacity is linked to an unpriced Draft quote. No payment was created and no mall, store, beacon, application, AR development or subscription record was deleted. Draft capacity changes create a new quote revision; finalized/paid quotes remain immutable.

## Public tables with own-column exceptions

| Table | Own columns without the full table prefix |
|---|---|
| `public.accessibility_preference` | `pref_id`, `pref_require_elev`, `pref_require_esc`, `pref_require_ramp`, `pref_require_stair`, `pref_updated_at` |
| `public.account_invite` | `a_invite_created_at`, `a_invite_expires_at`, `a_invite_id`, `a_invite_is_used`, `a_invite_token` |
| `public.admin_account_email_attempt` | `attempted_at` |
| `public.admin_notification` | `admin_notif_action_label`, `admin_notif_action_url`, `admin_notif_actor_role`, `admin_notif_created_at`, `admin_notif_id`, `admin_notif_is_archived`, `admin_notif_is_read`, `admin_notif_message`, `admin_notif_read_at`, `admin_notif_source_id`, `admin_notif_source_label`, `admin_notif_source_type`, `admin_notif_title`, `admin_notif_type`, `workflow_event_key` |
| `public.admin_password_request` | `apr_claimed_at`, `apr_expires_at`, `apr_issued_at`, `apr_request_fingerprint`, `apr_request_kind`, `apr_superseded_at` |
| `public.agreement_versions` | `content_hash`, `is_current`, `published_at`, `version` |
| `public.analytics_daily_snapshot` | `daily_avg_duration_seconds`, `daily_completed_sessions`, `daily_date`, `daily_id`, `daily_new_users`, `daily_returning_users`, `daily_revenue`, `daily_top_destination_node_type`, `daily_total_sessions` |
| `public.analytics_hourly_snapshot` | `hourly_date`, `hourly_hour`, `hourly_id`, `hourly_session_count` |
| `public.app_user` | `user_created_at`, `user_deleted_at`, `user_dob`, `user_email`, `user_gender`, `user_id`, `user_last_login`, `user_name`, `user_role` |
| `public.application_entry_point` | `app_entry_point_created_at`, `app_entry_point_description`, `app_entry_point_id`, `app_entry_point_label`, `app_entry_point_updated_at` |
| `public.application_floor_plan` | `accessible_routes`, `app_floor_plan_accessibility_route`, `app_floor_plan_created_at`, `app_floor_plan_emergency_route`, `app_floor_plan_file_name`, `app_floor_plan_file_size`, `app_floor_plan_id`, `app_floor_plan_image`, `app_floor_plan_meter_length`, `app_floor_plan_mime_type`, `app_floor_plan_reference_line`, `app_floor_plan_storage_path`, `app_floor_plan_updated_at`, `emergency_routes`, `plan_calibration`, `plan_filename` |
| `public.application_review_history` | `decision_status`, `history_id`, `payload`, `recovered`, `rejection_reason`, `review_round`, `reviewed_at` |
| `public.beacon_node_assignment` | `assignment_created_at`, `assignment_id`, `assignment_updated_at` |
| `public.beacon_scan_log` | `bscan_id`, `bscan_is_strongest_signal`, `bscan_rssi_value`, `bscan_scanned_at` |
| `public.beacon_ticket` | `onsite_fee_cent`, `onsite_paid_at`, `service_kind`, `ticket_current_status`, `ticket_id`, `ticket_issue`, `ticket_reported_at` |
| `public.beacon_ticket_log` | `ticket_log_changed_at`, `ticket_log_id`, `ticket_log_notes`, `ticket_log_status` |
| `public.contract` | `allowance_end`, `allowance_start`, `annual_payment_correction`, `cancellation_effective_at`, `cancellation_requested_at`, `capacity_snapshot`, `change_type`, `is_test`, `onboarding_recalculation`, `pricing_model`, `scheduled`, `tier_snapshot` |
| `public.contract_payment_request` | `amount_cent`, `checkout_url`, `confirmation_message`, `confirmed_at`, `created_at`, `details`, `fee_type`, `fulfilled_at`, `fulfillment_error`, `owner_confirmed_map_revision`, `paid_at`, `payment_reference`, `paymongo_payment_id`, `pricing_model`, `reconciliation_reason`, `request_id`, `status` |
| `public.floor` | `quoted_area_sqm`, `quoted_connectors`, `quoted_hallway_sqm` |
| `public.floor_calibration` | `calibration_created_at`, `calibration_id`, `calibration_path_loss_exponent`, `calibration_pixel_per_meter`, `calibration_real_meters`, `calibration_ref_end_x`, `calibration_ref_end_y`, `calibration_ref_label`, `calibration_ref_start_x`, `calibration_ref_start_y`, `calibration_updated_at` |
| `public.inquiry_activity` | `action`, `created_at`, `details`, `id` |
| `public.inquiry_correction` | `after_data`, `before_data`, `created_at`, `expires_at`, `id`, `revoked_at`, `token_hash`, `used_at` |
| `public.inquiry_inbox_cursor` | `last_uid`, `mailbox`, `uid_validity`, `updated_at` |
| `public.inquiry_message` | `i_message_delivered_at`, `i_message_delivery_status`, `i_message_email_id`, `i_message_id`, `i_message_is_read`, `i_message_kind`, `i_message_message`, `i_message_request_id`, `i_message_sender_email`, `i_message_sender_type`, `i_message_sent_at` |
| `public.inquiry_note` | `body`, `created_at`, `id`, `request_id` |
| `public.inquiry_portal_access` | `expires_at`, `revoked_at`, `token_hash` |
| `public.inquiry_read_receipt` | `last_message_id`, `read_at` |
| `public.inquiry_submission_details` | `barangay`, `consent_accepted`, `consent_text`, `pricing_estimate`, `pricing_inputs`, `rate_version`, `received_at` |
| `public.mall` | `is_subscription_test` |
| `public.mall_account_invitation` | `accepted_at`, `age`, `birthday`, `contact`, `created_at`, `delivery_error`, `delivery_generation`, `delivery_status`, `email`, `expires_at`, `full_name`, `id`, `job_title`, `last_attempt_at`, `lease_until`, `request_key`, `requires_password`, `role`, `status`, `token_hash` |
| `public.mall_admin_account` | `created_at`, `setup_completed_at`, `username` |
| `public.mall_billing_information` | `billing_address`, `billing_email`, `billing_name`, `revision`, `updated_at` |
| `public.mall_onboarding` | `agreement_acceptance`, `completed_at`, `establishments`, `establishments_completed_at`, `floors_configured_at`, `floors_deferred_at`, `legacy_approved`, `offer`, `onboarding_fee_cent`, `onboarding_floor_count`, `prepayment_acceptance`, `pricing_model`, `profile_completed_at`, `profile_draft`, `revision`, `selected_tier_key` |
| `public.mall_payment_checkout` | `amount_cent`, `confirmed_at`, `livemode`, `payment_id`, `payment_source`, `session_id` |
| `public.mall_paymongo_customer` | `created_at`, `creation_key`, `customer_id`, `livemode` |
| `public.mall_service_request` | `allowance_end`, `allowance_start`, `allowance_units`, `completed_at`, `consumed_units`, `created_at`, `inputs`, `kind`, `priority`, `queued_at`, `quote`, `service_id`, `status` |
| `public.map_application_floor_source` | `changed`, `reused_image` |
| `public.navar_rate_card` | `created_at`, `is_current`, `rates`, `tiers`, `version` |
| `public.navigation_plan` | `plan_created_at`, `plan_id`, `plan_is_active` |
| `public.navigation_plan_destination` | `plan_dest_distance_from_current`, `plan_dest_id`, `plan_dest_is_completed`, `plan_dest_priority_rank` |
| `public.navigation_session` | `navsesh_arrived_time`, `navsesh_date`, `navsesh_id`, `navsesh_is_completed`, `navsesh_is_emergency`, `navsesh_route_pref`, `navsesh_start_time` |
| `public.node_map_editor_identity` | `beacon_ids`, `node_ids` |
| `public.node_map_snapshot` | `created_at`, `name`, `payload`, `snapshot_id` |
| `public.notif_preference` | `notifpref_id`, `notifpref_nav_updates`, `notifpref_prom_alerts` |
| `public.notification` | `notif_action_label`, `notif_action_url`, `notif_created_at`, `notif_id`, `notif_is_archived`, `notif_is_read`, `notif_message`, `notif_read_at`, `notif_target_role`, `notif_title`, `notif_type` |
| `public.onboarding_quote` | `amount_cent`, `breakdown`, `capacity`, `created_at`, `expires_at`, `finalized_at`, `is_test`, `preferred_tier`, `quote_id`, `raw_inputs`, `requires_review`, `revision`, `status`, `survey_reason` |
| `public.onboarding_quote_floor` | `area_sqm`, `connectors`, `connectors_defaulted`, `floor_num`, `hallway_defaulted`, `hallway_sqm` |
| `public.operating_hours` | `opthrs_close_time`, `opthrs_day_of_week`, `opthrs_id`, `opthrs_is_closed`, `opthrs_is_inquiry`, `opthrs_is_mall`, `opthrs_is_store`, `opthrs_open_time` |
| `public.promotion_email_blast` | `blast_id`, `created_at`, `failed_count`, `finished_at`, `mall_id`, `recipient_count`, `requested_by`, `sent_count`, `status` |
| `public.promotion_interaction` | `interaction_id`, `interaction_source`, `interaction_timestamp`, `interaction_type` |
| `public.stall_application` | `s_application_created_at`, `s_application_id`, `s_application_status`, `s_application_updated_at` |
| `public.stall_expansion` | `created_at`, `id`, `pricing_version`, `review_note`, `revision`, `status`, `submitted_at`, `updated_at` |
| `public.stall_expansion_event` | `created_at`, `id`, `note`, `status` |
| `public.stall_expansion_floor` | `filename`, `meter_length`, `mime`, `plan`, `previous_plans`, `quantity`, `reference_line` |
| `public.stall_expansion_item` | `contact_num`, `contact_person`, `email`, `location`, `name`, `position` |
| `public.stall_floor_plan` | `s_floor_plan_created_at`, `s_floor_plan_id`, `s_floor_plan_image`, `s_floor_plan_updated_at` |
| `public.store_payment_method` | `store_pm_created_at`, `store_pm_id`, `store_pm_name`, `store_pm_updated_at` |
| `public.subscription_event` | `created_at`, `event_id`, `event_key`, `kind`, `message`, `title` |
| `public.subscription_test_payment` | `amount_cent`, `simulated_at` |
| `public.subscription_tier` | `free_stalls_per_year`, `included_visits_per_year`, `s_tier_additional_stall_fee`, `s_tier_analytics_level`, `s_tier_analytics_tools`, `s_tier_annual_fee`, `s_tier_ar_priority`, `s_tier_battery_replacement`, `s_tier_beacon_allocation`, `s_tier_beacon_replacement_fee`, `s_tier_created_at`, `s_tier_diagnosis`, `s_tier_extra_onsite_visit_fee`, `s_tier_free_extra_stalls_per_year`, `s_tier_grace_period_days`, `s_tier_id`, `s_tier_included_onsite_visits`, `s_tier_included_tenant_count`, `s_tier_key`, `s_tier_label`, `s_tier_map_update_fee_per_floor`, `s_tier_map_update_pricing`, `s_tier_map_update_rate`, `s_tier_map_updates_per_year`, `s_tier_max_admin_account`, `s_tier_max_floors`, `s_tier_max_gfa`, `s_tier_onboarding_fee`, `s_tier_onsite_dispatch_sla`, `s_tier_reinstatement_rate`, `s_tier_remote_response_sla`, `s_tier_replacement_unit_cost`, `s_tier_spare_units_onsite`, `s_tier_updated_at` |
| `public.suspension` | `affected_ar_ids` |
| `public.system_settings` | `settings_beacon_uuid`, `settings_created_at`, `settings_id` |
| `public.tenant_account` | `accepted_at`, `is_active`, `last_login_at`, `updated_at` |
| `public.thread_admin_read` | `last_message_id`, `read_at` |
| `public.thread_message` | `message_content`, `message_id`, `message_sender_type`, `message_sent_at` |
| `public.transaction_history` | `created_at`, `trans_amount`, `trans_description`, `trans_id`, `trans_reference`, `trans_status`, `trans_type` |
| `public.user_mall_visit` | `visit_first_visit_date`, `visit_id`, `visit_total_session_count` |
| `public.user_session` | `session_id`, `session_is_active`, `session_last_activity`, `session_start` |

## Private tables

- `app_private.application_reset_archive`: `application_id`, `archive_id`, `archived_at`, `archived_by`, `mall_id`, `payload`, `reason`
- `app_private.brand_mall_creator`:  (foreign-key exceptions: `brand_id`, `mall_id`)
- `app_private.edge_throttle`: `last_at`, `throttle_key`
- `app_private.email_unsubscribe_token`: `created_at`, `token` (foreign-key exceptions: `user_id`)
- `app_private.map_intake_submission`: `created_at`, `token` (foreign-key exceptions: `mall_id`, `application_id`, `source_application_id`, `created_by`)
- `app_private.map_manual_payment_receipt`: `amount_cent`, `recorded_at` (foreign-key exceptions: `request_id`, `mall_id`, `actor_id`)
- `app_private.onboarding_contract_archive`: `archived_at`, `contract_id`, `mall_id`, `reason`, `record`
- `app_private.onboarding_store_link`: `entry_number`, `mall_id` (foreign-key exceptions: `store_id`)
- `app_private.stall_payment_receipt`: `amount_cent`, `recorded_at` (foreign-key exceptions: `request_id`, `mall_id`, `actor_id`)
- `app_private.web_profile_cleanup_archive`: `archived_at`, `profile`, `user_id`
- `app_private.workflow_cleanup_archive`: `archive_id`, `archived_at`, `mall_id`, `payload`, `reason`, `record_id`, `record_type`
- `app_private.workflow_monitor_event`: `created_at`, `event_key`, `kind`, `mall_id`, `message`, `title`

The complete column-by-column inventory, including all foreign-key exceptions, is in [database-column-prefix-audit.csv](database-column-prefix-audit.csv).


-- Supabase PostgreSQL security hardening.
-- Run in Supabase SQL Editor after supabase_schema.sql.
-- This script does not change subscription data or promote accounts.

BEGIN;

-- Authenticated users may edit only their own public profile fields.
REVOKE UPDATE ON public.profiles FROM PUBLIC, anon, authenticated;
REVOKE UPDATE (
	id,
	email,
	full_name,
	phone_number,
	is_active,
	subscription_expires_at,
	role,
	created_at,
	updated_at,
	subscription_status,
	trial_started_at,
	preferred_language
) ON public.profiles FROM PUBLIC, anon, authenticated;
GRANT UPDATE (full_name, phone_number, preferred_language)
	ON public.profiles TO authenticated;

-- Admin RPCs remain callable by authenticated sessions; each function checks
-- public.is_admin(). Do not expose their SECURITY DEFINER entry points to anon.
REVOKE EXECUTE ON FUNCTION public.is_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;

REVOKE EXECUTE ON FUNCTION public.activate_subscription_one_month(UUID)
	FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.extend_subscription(UUID, INT)
	FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.deactivate_subscription(UUID)
	FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.reset_user_device_binding(UUID)
	FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.toggle_user_active_status(UUID, BOOLEAN, TIMESTAMPTZ)
	FROM PUBLIC, anon;

-- The expiry sweeper is for a trusted pg_cron/database-owner job, not an RPC
-- that every authenticated user can invoke.
REVOKE ALL ON FUNCTION public.expire_stale_subscriptions()
	FROM PUBLIC, anon, authenticated;

-- Remove any legacy unauthenticated first-admin bootstrap function.
DROP FUNCTION IF EXISTS public.promote_self_to_admin_bootstrap();

-- Confirm the expected initial admin already exists; this script never grants
-- the role to an account or changes existing administrators.
DO $$
BEGIN
	IF NOT EXISTS (
		SELECT 1
		FROM public.profiles
		WHERE LOWER(BTRIM(email)) = 'ooenserat@gmail.com'
		  AND role = 'admin'
	) THEN
		RAISE EXCEPTION 'Expected admin profile ooenserat@gmail.com with role admin was not found';
	END IF;
END;
$$;

COMMIT;

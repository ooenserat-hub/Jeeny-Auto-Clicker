-- Jeeny Auto-Clicker: security hardening migration
-- Apply AFTER supabase_schema.sql in the Supabase SQL Editor.
-- Safe to re-run. Does not delete user data.

BEGIN;

-- Prevent users from changing privileged profile columns (especially role).
-- The app currently needs users to update only these profile fields directly.
REVOKE UPDATE ON TABLE public.profiles FROM PUBLIC, anon, authenticated;
GRANT UPDATE (preferred_language, full_name, phone_number)
  ON TABLE public.profiles TO authenticated;

-- Expiry sweep is maintenance-only. Supabase cron runs as its owner;
-- authenticated clients must not be able to expire every user's subscription.
REVOKE ALL ON FUNCTION public.expire_stale_subscriptions() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.expire_stale_subscriptions() TO service_role;

-- Admin checks should not be callable by anonymous clients.
REVOKE ALL ON FUNCTION public.is_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;

-- Bootstrap is restricted to the designated owner email and first admin only.
CREATE OR REPLACE FUNCTION public.promote_self_to_admin_bootstrap()
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    existing_admin_count INT;
    updated_rows INT;
    jwt_email TEXT := lower(coalesce(auth.jwt() ->> 'email', ''));
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
    END IF;

    IF jwt_email <> 'ooenserat@gmail.com' THEN
        RAISE EXCEPTION 'BOOTSTRAP_EMAIL_NOT_ALLOWED';
    END IF;

    SELECT COUNT(*) INTO existing_admin_count
    FROM public.profiles
    WHERE role = 'admin';

    IF existing_admin_count > 0 AND NOT public.is_admin() THEN
        RAISE EXCEPTION 'ADMIN_ALREADY_EXISTS';
    END IF;

    UPDATE public.profiles
    SET role = 'admin'
    WHERE id = auth.uid()
      AND lower(email) = 'ooenserat@gmail.com';

    GET DIAGNOSTICS updated_rows = ROW_COUNT;
    IF updated_rows <> 1 THEN
        RAISE EXCEPTION 'OWNER_PROFILE_NOT_FOUND';
    END IF;

    RETURN TRUE;
END;
$$;

REVOKE ALL ON FUNCTION public.promote_self_to_admin_bootstrap() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.promote_self_to_admin_bootstrap() TO authenticated;

COMMIT;

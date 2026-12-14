-- Jeeny Auto-Clicker app compatibility and least-privilege migration.
-- Safe to re-run. Adds the idempotency key required by the current app.
BEGIN;

ALTER TABLE public.accepted_orders_log
  ADD COLUMN IF NOT EXISTS client_order_id TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS accepted_orders_log_client_order_unique
  ON public.accepted_orders_log (user_id, client_order_id);

-- Keep ordinary authenticated clients from running the global expiry sweep.
REVOKE ALL ON FUNCTION public.expire_stale_subscriptions()
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.expire_stale_subscriptions()
  TO service_role;

-- Preserve profile editing while preventing self-service changes to role,
-- subscription state, identity, and timestamps.
REVOKE UPDATE ON TABLE public.profiles
  FROM PUBLIC, anon, authenticated;
REVOKE UPDATE (id, email, is_active, subscription_expires_at, role,
  created_at, updated_at, subscription_status, trial_started_at)
  ON TABLE public.profiles FROM PUBLIC, anon, authenticated;
GRANT UPDATE (full_name, phone_number, preferred_language)
  ON TABLE public.profiles TO authenticated;

COMMIT;

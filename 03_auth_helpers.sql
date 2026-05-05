CREATE OR REPLACE FUNCTION api.session_token() RETURNS text AS $$
  SELECT NULLIF(current_setting('request.cookies', true), '')::jsonb->>'session';
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION api.is_authenticated() RETURNS boolean AS $$
  SELECT EXISTS (
    SELECT 1 FROM api.sessions
    WHERE key = api.session_token()
      AND expires_at > NOW()
  );
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION api.current_user_id() RETURNS int AS $$
  SELECT (value->>'user_id')::int
  FROM api.sessions
  WHERE key = api.session_token()
    AND expires_at > NOW();
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION api.require_auth() RETURNS boolean AS $$
BEGIN
  IF NOT api.is_authenticated() THEN
    PERFORM set_config('response.headers', '[{"Location": "/rpc/login"}]', true);
    PERFORM set_config('response.status', '302', true);
    RETURN false;
  END IF;
  RETURN true;
END;
$$ LANGUAGE plpgsql;

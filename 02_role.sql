DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'auth_user') THEN
    CREATE ROLE auth_user NOINHERIT LOGIN PASSWORD 'auth_user_password';
  END IF;
END
$$;

GRANT USAGE ON SCHEMA api TO auth_user;
GRANT ALL ON api.posts TO auth_user;
GRANT ALL ON api.users TO auth_user;
GRANT ALL ON api.sessions TO auth_user;
GRANT USAGE, SELECT ON SEQUENCE api.posts_id_seq TO auth_user;
GRANT USAGE, SELECT ON SEQUENCE api.users_id_seq TO auth_user;

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE SCHEMA IF NOT EXISTS api;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'text/html') THEN
    CREATE DOMAIN "text/html" AS TEXT;
  END IF;
END
$$;

CREATE TABLE IF NOT EXISTS api.users (
  id           SERIAL PRIMARY KEY,
  username     TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS api.posts (
  id            SERIAL PRIMARY KEY,
  title         VARCHAR(255) NOT NULL CHECK(title <> ''),
  content       TEXT,
  user_id       INT REFERENCES api.users(id),
  search_vector tsvector GENERATED ALWAYS AS (
    to_tsvector('english', title || ' ' || COALESCE(content, ''))
  ) STORED,
  created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE UNLOGGED TABLE IF NOT EXISTS api.sessions (
  key        TEXT PRIMARY KEY,
  value      JSONB NOT NULL,
  expires_at TIMESTAMP NOT NULL
);

CREATE INDEX IF NOT EXISTS posts_search_vector_idx ON api.posts USING GIN(search_vector);
CREATE INDEX IF NOT EXISTS posts_title_trgm_idx    ON api.posts USING GIN(title gin_trgm_ops);

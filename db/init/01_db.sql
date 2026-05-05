CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS api;

CREATE TABLE IF NOT EXISTS api.posts (
  id SERIAL PRIMARY KEY,
  title VARCHAR(255) NOT NULL CHECK(title <> ''),
  content TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS api.users (
  id SERIAL PRIMARY KEY,
  username TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- UNLOGGED table used as a key-value store for sessions
CREATE UNLOGGED TABLE IF NOT EXISTS api.sessions (
  key TEXT PRIMARY KEY,
  value JSONB NOT NULL,
  expires_at TIMESTAMP NOT NULL
);

ALTER TABLE api.posts ADD COLUMN IF NOT EXISTS user_id INT REFERENCES api.users(id);

CREATE EXTENSION IF NOT EXISTS pg_trgm;

ALTER TABLE api.posts ADD COLUMN IF NOT EXISTS search_vector tsvector
  GENERATED ALWAYS AS (
    to_tsvector('english', title || ' ' || COALESCE(content, ''))
  ) STORED;

CREATE INDEX IF NOT EXISTS posts_search_vector_idx ON api.posts USING GIN(search_vector);
CREATE INDEX IF NOT EXISTS posts_title_trgm_idx    ON api.posts USING GIN(title gin_trgm_ops);

INSERT INTO api.users (username, password_hash)
SELECT 'admin', crypt('admin' || COALESCE(current_setting('app.secret', true), ''), gen_salt('bf', 10))
WHERE NOT EXISTS (SELECT 1 FROM api.users WHERE username = 'admin');

INSERT INTO api.posts (title, content, user_id)
SELECT 'PostgREST', 'Notes from learning PostgREST & HTMX', (SELECT id FROM api.users WHERE username = 'admin')
WHERE NOT EXISTS (SELECT 1 FROM api.posts);

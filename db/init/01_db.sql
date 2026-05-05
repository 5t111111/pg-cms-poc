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

INSERT INTO api.posts (title, content)
SELECT 'PostgREST', 'Notes from learning PostgREST & HTMX'
WHERE NOT EXISTS (SELECT 1 FROM api.posts);

INSERT INTO api.users (username, password_hash)
SELECT 'admin', crypt('admin' || COALESCE(current_setting('app.secret', true), ''), gen_salt('bf', 10))
WHERE NOT EXISTS (SELECT 1 FROM api.users WHERE username = 'admin');

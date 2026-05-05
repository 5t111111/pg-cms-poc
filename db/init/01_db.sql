CREATE SCHEMA IF NOT EXISTS api;

CREATE TABLE IF NOT EXISTS api.notes (
  id SERIAL PRIMARY KEY,
  title VARCHAR(255) NOT NULL CHECK(title <> ''),
  content TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO api.notes (title, content)
SELECT 'PostgREST', 'Notes from learning PostgREST & HTMX'
WHERE NOT EXISTS (SELECT 1 FROM api.notes);

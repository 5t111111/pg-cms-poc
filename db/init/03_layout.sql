DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'text/html') THEN
    CREATE DOMAIN "text/html" AS TEXT;
  END IF;
END
$$;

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

CREATE OR REPLACE FUNCTION api.layout(_title text, _body text) RETURNS "text/html" AS $$
DECLARE
  v_sidebar text;
  v_shell   text;
BEGIN
  v_sidebar := $sidebar$
    <aside class="fixed inset-y-0 left-0 w-56 bg-slate-900 flex flex-col">
      <div class="flex items-center px-5 h-14 border-b border-slate-700/60">
        <span class="text-white font-bold tracking-tight">PG CMS PoC</span>
      </div>
      <nav class="flex-1 px-2 py-4 space-y-0.5 overflow-y-auto">
        <a href="/rpc/posts"
          class="flex items-center px-3 py-2 rounded-md text-slate-400 hover:bg-slate-800 hover:text-white text-sm font-medium transition-colors">
          Posts
        </a>
        <a href="/rpc/posts_search"
          class="flex items-center px-3 py-2 rounded-md text-slate-400 hover:bg-slate-800 hover:text-white text-sm font-medium transition-colors">
          Search
        </a>
        <a href="/rpc/posts_new"
          class="flex items-center px-3 py-2 rounded-md text-slate-400 hover:bg-slate-800 hover:text-white text-sm font-medium transition-colors">
          New Post
        </a>
      </nav>
      <div class="px-2 py-3 border-t border-slate-700/60">
        <button hx-post="/rpc/logout"
          class="w-full flex items-center px-3 py-2 rounded-md text-slate-500 hover:bg-slate-800 hover:text-slate-300 text-sm font-medium transition-colors bg-transparent border-0 cursor-pointer text-left">
          Sign out
        </button>
      </div>
    </aside>
  $sidebar$;

  IF api.is_authenticated() THEN
    v_shell :=
      '<div class="flex min-h-screen bg-gray-50">'
      || v_sidebar
      || '<div class="ml-56 flex-1"><main class="p-8 max-w-5xl mx-auto">'
      || _body
      || '</main></div></div>';
  ELSE
    v_shell :=
      '<div class="min-h-screen bg-slate-900 flex items-center justify-center p-6">'
      || _body
      || '</div>';
  END IF;

  RETURN FORMAT($html$<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>%1$s - PG CMS PoC</title>
  <script src="https://cdn.jsdelivr.net/npm/@tailwindcss/browser@4"></script>
  <script src="https://cdn.jsdelivr.net/npm/htmx.org@2.0.10/dist/htmx.min.js" integrity="sha384-H5SrcfygHmAuTDZphMHqBJLc3FhssKjG7w/CeCpFReSfwBWDTKpkzPP8c+cLsK+V" crossorigin="anonymous"></script>
</head>
<body class="antialiased" hx-boost="true" hx-headers='{"Accept": "text/html"}'>
%2$s
</body>
</html>$html$, _title, v_shell);
END;
$$ LANGUAGE plpgsql STABLE;

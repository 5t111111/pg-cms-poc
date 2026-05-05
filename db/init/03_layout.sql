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
          class="flex items-center gap-2.5 px-3 py-2 rounded-md text-slate-400 hover:bg-slate-800 hover:text-white text-sm font-medium transition-colors">
          <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="1.5" stroke="currentColor" class="w-4 h-4 shrink-0">
            <path stroke-linecap="round" stroke-linejoin="round" d="M3.75 12h16.5m-16.5 3.75h16.5M3.75 19.5h16.5M5.625 4.5h12.75a1.875 1.875 0 0 1 0 3.75H5.625a1.875 1.875 0 0 1 0-3.75Z" />
          </svg>
          Posts
        </a>
        <a href="/rpc/posts_search"
          class="flex items-center gap-2.5 px-3 py-2 rounded-md text-slate-400 hover:bg-slate-800 hover:text-white text-sm font-medium transition-colors">
          <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="1.5" stroke="currentColor" class="w-4 h-4 shrink-0">
            <path stroke-linecap="round" stroke-linejoin="round" d="m21 21-5.197-5.197m0 0A7.5 7.5 0 1 0 5.196 5.196a7.5 7.5 0 0 0 10.607 10.607Z" />
          </svg>
          Search
        </a>
        <a href="/rpc/posts_new"
          class="flex items-center gap-2.5 px-3 py-2 rounded-md text-slate-400 hover:bg-slate-800 hover:text-white text-sm font-medium transition-colors">
          <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="1.5" stroke="currentColor" class="w-4 h-4 shrink-0">
            <path stroke-linecap="round" stroke-linejoin="round" d="m16.862 4.487 1.687-1.688a1.875 1.875 0 1 1 2.652 2.652L10.582 16.07a4.5 4.5 0 0 1-1.897 1.13L6 18l.8-2.685a4.5 4.5 0 0 1 1.13-1.897l8.932-8.931Zm0 0L19.5 7.125M18 14v4.75A2.25 2.25 0 0 1 15.75 21H5.25A2.25 2.25 0 0 1 3 18.75V8.25A2.25 2.25 0 0 1 5.25 6H10" />
          </svg>
          New Post
        </a>
      </nav>
      <div class="px-2 py-3 border-t border-slate-700/60">
        <button hx-post="/rpc/logout"
          class="w-full flex items-center gap-2.5 px-3 py-2 rounded-md text-slate-500 hover:bg-slate-800 hover:text-slate-300 text-sm font-medium transition-colors bg-transparent border-0 cursor-pointer text-left">
          <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" stroke-width="1.5" stroke="currentColor" class="w-4 h-4 shrink-0">
            <path stroke-linecap="round" stroke-linejoin="round" d="M15.75 9V5.25A2.25 2.25 0 0 0 13.5 3h-6a2.25 2.25 0 0 0-2.25 2.25v13.5A2.25 2.25 0 0 0 7.5 21h6a2.25 2.25 0 0 0 2.25-2.25V15M12 9l-3 3m0 0 3 3m-3-3h12.75" />
          </svg>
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

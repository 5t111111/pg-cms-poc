DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'text/html') THEN
    CREATE DOMAIN "text/html" AS TEXT;
  END IF;
END
$$;

-- Get session token from cookie
CREATE OR REPLACE FUNCTION api.session_token() RETURNS text AS $$
  SELECT NULLIF(current_setting('request.cookies', true), '')::jsonb->>'session';
$$ LANGUAGE sql STABLE;

-- Check if the current request has a valid session
CREATE OR REPLACE FUNCTION api.is_authenticated() RETURNS boolean AS $$
  SELECT EXISTS (
    SELECT 1 FROM api.sessions
    WHERE key = api.session_token()
      AND expires_at > NOW()
  );
$$ LANGUAGE sql STABLE;

-- Guard function: sets 302 redirect to login page if not authenticated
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
  SELECT FORMAT($html$
    <!DOCTYPE html>
    <html lang="en">
    <head>
      <meta charset="UTF-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <title>%1$s - PG CMS PoC</title>
      <script src="https://cdn.jsdelivr.net/npm/@tailwindcss/browser@4"></script>
      <script src="https://cdn.jsdelivr.net/npm/htmx.org@2.0.10/dist/htmx.min.js" integrity="sha384-H5SrcfygHmAuTDZphMHqBJLc3FhssKjG7w/CeCpFReSfwBWDTKpkzPP8c+cLsK+V" crossorigin="anonymous"></script>
    </head>
    <body class="bg-gray-100 min-h-screen" hx-headers='{"Accept": "text/html"}'>
      <nav class="bg-gray-900 text-white px-6 py-4 flex items-center gap-6">
        <a href="/rpc/posts" class="font-bold text-lg">PG CMS PoC</a>
        %3$s
      </nav>
      <main class="max-w-5xl mx-auto px-6 py-8">
        %2$s
      </main>
    </body>
    </html>
  $html$,
  _title,
  _body,
  CASE WHEN api.is_authenticated() THEN $nav$
    <a href="/rpc/posts" class="hover:text-gray-300">Posts</a>
    <a href="/rpc/posts_new" class="hover:text-gray-300">Create Post</a>
    <button hx-post="/rpc/logout"
      class="ml-auto bg-transparent border-0 text-white text-sm cursor-pointer hover:text-gray-300 p-0">
      Logout
    </button>
  $nav$ ELSE '' END
  )
$$ LANGUAGE sql STABLE;

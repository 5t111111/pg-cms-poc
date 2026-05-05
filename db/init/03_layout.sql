DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'text/html') THEN
    CREATE DOMAIN "text/html" AS TEXT;
  END IF;
END
$$;

CREATE OR REPLACE FUNCTION api.layout(_title text, _body text) RETURNS "text/html" AS $$
  SELECT FORMAT($html$
    <!DOCTYPE html>
    <html lang="en">
    <head>
      <meta charset="UTF-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <title>%1$s - Note App</title>
      <script src="https://cdn.jsdelivr.net/npm/@tailwindcss/browser@4"></script>
      <script src="https://cdn.jsdelivr.net/npm/htmx.org@2.0.10/dist/htmx.min.js" integrity="sha384-H5SrcfygHmAuTDZphMHqBJLc3FhssKjG7w/CeCpFReSfwBWDTKpkzPP8c+cLsK+V" crossorigin="anonymous"></script>
    </head>
    <body class="bg-gray-100 min-h-screen" hx-headers='{"Accept": "text/html"}'>
      <nav class="bg-gray-900 text-white px-6 py-4 flex items-center gap-6">
        <a href="/rpc/index" class="font-bold text-lg">Note App</a>
        <a href="/rpc/index" class="hover:text-gray-300">Notes</a>
        <a href="/rpc/new" class="hover:text-gray-300">Create Note</a>
      </nav>
      <main class="max-w-5xl mx-auto px-6 py-8">
        %2$s
      </main>
    </body>
    </html>
  $html$, _title, _body)
$$ language sql stable;

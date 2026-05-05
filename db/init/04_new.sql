CREATE OR REPLACE FUNCTION api.add_note(_title text, _content text) RETURNS "text/html" AS $$
  BEGIN
    INSERT INTO api.notes(title, content) VALUES (_title, _content);
    RETURN 'Note added successfully.' AS result;
  EXCEPTION
    WHEN others THEN
      RAISE NOTICE 'An error occurred: %', SQLERRM;
      RETURN 'An error occurred.' AS result;
  END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION api.new() RETURNS "text/html" AS $$
  SELECT $html$
    <!DOCTYPE html>
    <html lang="en">
    <head>
      <meta charset="UTF-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <title>Note Taking App</title>
      <script src="https://cdn.tailwindcss.com"></script>
      <script src="https://unpkg.com/htmx.org"></script>
    </head>

    <body class="bg-gray-100 min-h-screen" hx-headers='{"Accept": "text/html"}'>
      <nav class="bg-gray-900 text-white px-6 py-4 flex items-center gap-6">
        <a href="/rpc/index" class="font-bold text-lg">Note App</a>
        <a href="/rpc/index" class="hover:text-gray-300">Notes</a>
        <a href="/rpc/new" class="hover:text-gray-300">Create Note</a>
      </nav>

      <div class="max-w-lg mx-auto px-6 py-8">
        <h2 class="text-2xl font-bold text-gray-800 mb-6">Create a New Note</h2>
        <form hx-post="/rpc/add_note" hx-trigger="submit" hx-on="htmx:afterRequest: this.reset()" hx-target="#response-area"
          class="bg-white rounded-lg shadow p-6 flex flex-col gap-4">
          <p class="text-green-600 text-sm" id="response-area"></p>
          <div class="flex flex-col gap-1">
            <label for="note-title" class="text-sm font-medium text-gray-700">Title</label>
            <input type="text" id="note-title" name="_title" placeholder="Enter note title" required
              class="border border-gray-300 rounded px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500">
          </div>
          <div class="flex flex-col gap-1">
            <label for="note-content" class="text-sm font-medium text-gray-700">Content</label>
            <textarea id="note-content" name="_content" rows="4" placeholder="Enter note content" required
              class="border border-gray-300 rounded px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500"></textarea>
          </div>
          <button type="submit"
            class="bg-blue-600 text-white px-4 py-2 rounded hover:bg-blue-700 text-sm font-medium self-start">
            Save Note
          </button>
        </form>
      </div>
    </body>
    </html>
  $html$;
$$ language sql;

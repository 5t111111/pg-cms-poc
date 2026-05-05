CREATE OR REPLACE FUNCTION api.note(_id int) RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  RETURN COALESCE(
    (SELECT api.layout(
      n.title,
      FORMAT($body$
        <div class="mb-6">
          <a href="/rpc/index" class="text-blue-600 hover:underline text-sm">← Back to Notes</a>
        </div>
        <h2 class="text-2xl font-bold text-gray-800 mb-1">%1$s</h2>
        <p class="text-gray-400 text-xs mb-4">%3$s</p>
        <div class="bg-white rounded-lg shadow p-6">
          <p class="text-gray-700 whitespace-pre-wrap">%2$s</p>
        </div>
      $body$,
      api.sanitize_html(n.title),
      api.sanitize_html(COALESCE(n.content, '')),
      to_char(n.created_at, 'YYYY/MM/DD HH24:MI')
      )
    )
    FROM api.notes n WHERE n.id = _id),
    api.layout('Not Found', '<p class="text-gray-500">Note not found.</p>')
  );
END;
$$ LANGUAGE plpgsql;

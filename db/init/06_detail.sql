CREATE OR REPLACE FUNCTION api.posts(_id int) RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  RETURN COALESCE(
    (SELECT api.layout(
      p.title,
      FORMAT($body$
        <div class="mb-6">
          <a href="/rpc/posts" class="text-blue-600 hover:underline text-sm">← Back to Posts</a>
        </div>
        <h2 class="text-2xl font-bold text-gray-800 mb-1">%1$s</h2>
        <p class="text-gray-400 text-xs mb-4">%3$s</p>
        <div class="bg-white rounded-lg shadow p-6">
          <p class="text-gray-700 whitespace-pre-wrap">%2$s</p>
        </div>
      $body$,
      api.sanitize_html(p.title),
      api.sanitize_html(COALESCE(p.content, '')),
      to_char(p.created_at, 'YYYY/MM/DD HH24:MI')
      )
    )
    FROM api.posts p WHERE p.id = _id),
    api.layout('Not Found', '<p class="text-gray-500">Post not found.</p>')
  );
END;
$$ LANGUAGE plpgsql;

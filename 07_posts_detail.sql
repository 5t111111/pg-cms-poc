-- Post detail page (GET /rpc/posts?_id=N)
CREATE OR REPLACE FUNCTION api.posts(_id int) RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  RETURN COALESCE(
    (SELECT api.layout(
      p.title,
      FORMAT($body$
        <div class="flex items-center justify-between mb-6">
          <a href="/rpc/posts" class="text-sm text-slate-500 hover:text-slate-700 transition-colors">← Back to Posts</a>
          <a href="/rpc/posts_edit?_id=%1$s" class="text-sm font-medium text-indigo-600 hover:text-indigo-800 transition-colors">Edit</a>
        </div>
        <article>
          <header class="mb-6">
            <h1 class="text-3xl font-bold text-slate-800 mb-2">%2$s</h1>
            <p class="text-slate-400 text-sm">By <span class="font-medium text-slate-500">%3$s</span> &middot; %4$s</p>
          </header>
          <div class="bg-white rounded-lg shadow-sm border border-slate-200 p-6">
            <div class="text-slate-700 whitespace-pre-wrap leading-relaxed">%5$s</div>
          </div>
        </article>
      $body$,
      p.id,
      api.sanitize_html(p.title),
      COALESCE(api.sanitize_html(u.username), '—'),
      to_char(p.created_at, 'YYYY/MM/DD HH24:MI'),
      api.sanitize_html(COALESCE(p.content, ''))
      )
    )
    FROM api.posts p
    LEFT JOIN api.users u ON u.id = p.user_id
    WHERE p.id = _id),
    api.layout('Not Found', $body$
      <div class="flex flex-col items-center justify-center py-24 text-center">
        <p class="text-6xl font-bold text-slate-200 mb-4">404</p>
        <p class="text-slate-500 mb-6">Post not found.</p>
        <a href="/rpc/posts" class="text-indigo-600 hover:text-indigo-800 text-sm font-medium">← Back to Posts</a>
      </div>
    $body$)
  );
END;
$$ LANGUAGE plpgsql;

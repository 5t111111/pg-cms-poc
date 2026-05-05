CREATE OR REPLACE FUNCTION api.sanitize_html(text) RETURNS text AS $$
  SELECT REPLACE(REPLACE(REPLACE(REPLACE(REPLACE($1, '&', '&amp;'), '"', '&quot;'),'>', '&gt;'),'<', '&lt;'), '''', '&apos;')
$$ language sql;

CREATE OR REPLACE FUNCTION api.html_post(api.posts, text) RETURNS text AS $$
  SELECT FORMAT($html$
    <tr class="hover:bg-slate-50 transition-colors">
      <td class="px-6 py-4">
        <a href="/rpc/posts?_id=%1$s" class="font-medium text-slate-800 hover:text-indigo-600 transition-colors">%2$s</a>
      </td>
      <td class="px-6 py-4 text-slate-500 text-sm">%4$s</td>
      <td class="px-6 py-4 text-slate-400 text-sm tabular-nums">%3$s</td>
      <td class="px-6 py-4 text-right">
        <a href="/rpc/posts?_id=%1$s" class="text-indigo-600 hover:text-indigo-800 text-sm font-medium">View →</a>
        <a href="/rpc/posts_edit?_id=%1$s" class="ml-4 text-slate-400 hover:text-slate-600 text-sm font-medium">Edit</a>
      </td>
    </tr>
  $html$,
  $1.id,
  api.sanitize_html($1.title),
  to_char($1.created_at, 'YYYY/MM/DD HH24:MI'),
  COALESCE(api.sanitize_html($2), '<span class="text-slate-300">—</span>')
  );
$$ language sql stable;

CREATE OR REPLACE FUNCTION api.html_posts_pagination(_page int, _total int, _total_pages int) RETURNS text AS $$
DECLARE
  v_per_page  CONSTANT int := 20;
  v_from      int := (_page - 1) * v_per_page + 1;
  v_to        int := LEAST(_page * v_per_page, _total);
  v_buttons   text;
BEGIN
  SELECT string_agg(
    CASE WHEN gs.n = _page
      THEN FORMAT(
        '<span class="inline-flex items-center justify-center w-9 h-9 text-sm font-semibold bg-indigo-600 text-white rounded-md">%s</span>',
        gs.n)
      ELSE FORMAT(
        '<button hx-get="/rpc/posts_page?_page=%1$s" hx-target="#posts-body" hx-swap="outerHTML" '
        || 'class="inline-flex items-center justify-center w-9 h-9 text-sm text-slate-600 hover:bg-slate-100 rounded-md transition-colors">%1$s</button>',
        gs.n)
    END,
    '' ORDER BY gs.n
  ) INTO v_buttons
  FROM generate_series(1, _total_pages) gs(n);

  RETURN FORMAT($pg$
    <div class="flex items-center justify-between mt-4">
      <p class="text-sm text-slate-500">Showing %1$s–%2$s of %3$s posts</p>
      <div class="flex items-center gap-1">
        %4$s
        %5$s
        %6$s
      </div>
    </div>
  $pg$,
  v_from, v_to, _total,
  CASE WHEN _page > 1
    THEN FORMAT(
      '<button hx-get="/rpc/posts_page?_page=%s" hx-target="#posts-body" hx-swap="outerHTML" '
      || 'class="inline-flex items-center px-3 h-9 text-sm text-slate-600 hover:bg-slate-100 rounded-md transition-colors">← Prev</button>',
      _page - 1)
    ELSE '<span class="inline-flex items-center px-3 h-9 text-sm text-slate-300 select-none">← Prev</span>'
  END,
  v_buttons,
  CASE WHEN _page < _total_pages
    THEN FORMAT(
      '<button hx-get="/rpc/posts_page?_page=%s" hx-target="#posts-body" hx-swap="outerHTML" '
      || 'class="inline-flex items-center px-3 h-9 text-sm text-slate-600 hover:bg-slate-100 rounded-md transition-colors">Next →</button>',
      _page + 1)
    ELSE '<span class="inline-flex items-center px-3 h-9 text-sm text-slate-300 select-none">Next →</span>'
  END
  );
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION api.html_posts_body(_page int DEFAULT 1) RETURNS text AS $$
DECLARE
  v_per_page    CONSTANT int := 20;
  v_offset      int := (_page - 1) * v_per_page;
  v_total       int;
  v_total_pages int;
  v_rows        text;
BEGIN
  SELECT COUNT(*) INTO v_total FROM api.posts;
  v_total_pages := GREATEST(1, CEIL(v_total::numeric / v_per_page));

  SELECT COALESCE(
    string_agg(api.html_post(p, u.username), '' ORDER BY p.created_at DESC),
    '<tr><td colspan="4" class="px-6 py-12 text-center text-slate-400">No posts yet.</td></tr>'
  ) INTO v_rows
  FROM api.posts p
  JOIN (
    SELECT id FROM api.posts ORDER BY created_at DESC LIMIT v_per_page OFFSET v_offset
  ) ids USING (id)
  LEFT JOIN api.users u ON u.id = p.user_id;

  RETURN FORMAT($html$
    <div id="posts-body">
      <div class="bg-white rounded-lg shadow-sm border border-slate-200 overflow-hidden">
        <table class="w-full text-left">
          <thead>
            <tr class="border-b border-slate-200 bg-slate-50">
              <th class="px-6 py-3 text-xs font-semibold text-slate-500 uppercase tracking-wider">Title</th>
              <th class="px-6 py-3 text-xs font-semibold text-slate-500 uppercase tracking-wider">Author</th>
              <th class="px-6 py-3 text-xs font-semibold text-slate-500 uppercase tracking-wider">Published</th>
              <th class="px-6 py-3"></th>
            </tr>
          </thead>
          <tbody class="divide-y divide-slate-100">%1$s</tbody>
        </table>
      </div>
      %2$s
    </div>
  $html$,
  v_rows,
  CASE WHEN v_total_pages > 1
    THEN api.html_posts_pagination(_page, v_total, v_total_pages)
    ELSE ''
  END
  );
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION api.posts() RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  RETURN api.layout('Posts', $header$
    <div class="flex items-center justify-between mb-8">
      <div>
        <h1 class="text-2xl font-bold text-slate-800">Posts</h1>
        <p class="text-slate-500 text-sm mt-1">Manage your published content</p>
      </div>
      <a href="/rpc/posts_new"
        class="inline-flex items-center gap-1.5 bg-indigo-600 hover:bg-indigo-700 text-white text-sm font-medium px-4 py-2 rounded-md transition-colors">
        + New Post
      </a>
    </div>
  $header$ || api.html_posts_body(1));
END;
$$ LANGUAGE plpgsql;

-- Pagination fragment endpoint (GET /rpc/posts_page?_page=N)
CREATE OR REPLACE FUNCTION api.posts_page(_page int DEFAULT 1) RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  RETURN api.html_posts_body(_page);
END;
$$ LANGUAGE plpgsql;

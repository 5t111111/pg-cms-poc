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

CREATE OR REPLACE FUNCTION api.html_all_posts() RETURNS text AS $$
  SELECT COALESCE(
    string_agg(api.html_post(p, u.username), '' ORDER BY p.id DESC),
    '<tr><td colspan="4" class="px-6 py-12 text-center text-slate-400">No posts yet.</td></tr>'
  )
  FROM api.posts p
  LEFT JOIN api.users u ON u.id = p.user_id;
$$ language sql;

CREATE OR REPLACE FUNCTION api.posts() RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  RETURN api.layout('Posts', $body$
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
        <tbody class="divide-y divide-slate-100">
  $body$
  || api.html_all_posts()
  || $body2$
        </tbody>
      </table>
    </div>
  $body2$);
END;
$$ LANGUAGE plpgsql;

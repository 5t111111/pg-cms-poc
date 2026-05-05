CREATE OR REPLACE FUNCTION api.sanitize_html(text) RETURNS text AS $$
  SELECT REPLACE(REPLACE(REPLACE(REPLACE(REPLACE($1, '&', '&amp;'), '"', '&quot;'),'>', '&gt;'),'<', '&lt;'), '''', '&apos;')
$$ language sql;

CREATE OR REPLACE FUNCTION api.html_post(api.posts) RETURNS text AS $$
  SELECT FORMAT($html$
    <div class="bg-white rounded-lg shadow p-4 hover:shadow-md transition-shadow">
      <a href="/rpc/posts?_id=%1$s" class="font-semibold text-gray-800 hover:text-blue-600">%2$s</a>
      <p class="text-gray-400 text-xs mt-1">%3$s</p>
    </div>
  $html$,
  $1.id,
  api.sanitize_html($1.title),
  to_char($1.created_at, 'YYYY/MM/DD HH24:MI')
  );
$$ language sql stable;

CREATE OR REPLACE FUNCTION api.html_all_posts() RETURNS text AS $$
  SELECT COALESCE(
    '<div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">'
      || string_agg(api.html_post(p), '' ORDER BY p.id) ||
    '</div>',
    '<p class="text-gray-500">No posts.</p>'
  )
  FROM api.posts p;
$$ language sql;

CREATE OR REPLACE FUNCTION api.posts() RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  RETURN api.layout('Posts',
    '<h2 class="text-2xl font-bold text-gray-800 mb-6">Posts</h2>'
    || api.html_all_posts()
  );
END;
$$ LANGUAGE plpgsql;

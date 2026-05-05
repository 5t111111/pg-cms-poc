CREATE OR REPLACE FUNCTION api.sanitize_html(text) RETURNS text AS $$
  SELECT REPLACE(REPLACE(REPLACE(REPLACE(REPLACE($1, '&', '&amp;'), '"', '&quot;'),'>', '&gt;'),'<', '&lt;'), '''', '&apos;')
$$ language sql;

CREATE OR REPLACE FUNCTION api.html_note(api.notes) RETURNS text AS $$
  SELECT FORMAT($html$
    <div class="bg-white rounded-lg shadow p-4">
      <h5 class="font-semibold text-gray-800 mb-2">%2$s</h5>
      <p class="text-gray-600 text-sm truncate">%3$s</p>
    </div>
  $html$,
  $1.id,
  api.sanitize_html($1.title),
  api.sanitize_html($1.content)
  );
$$ language sql stable;

CREATE OR REPLACE FUNCTION api.html_all_notes() RETURNS text AS $$
  SELECT COALESCE(
    '<div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">'
      || string_agg(api.html_note(n), '' ORDER BY n.id) ||
    '</div>',
    '<p class="text-gray-500">No notes.</p>'
  )
  FROM api.notes n;
$$ language sql;

CREATE OR REPLACE FUNCTION api.index() RETURNS "text/html" AS $$
  SELECT api.layout('Notes',
    '<h2 class="text-2xl font-bold text-gray-800 mb-6">Notes</h2>'
    || api.html_all_notes()
  );
$$ language sql;

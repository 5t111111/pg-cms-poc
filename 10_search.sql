-- Search results fragment (GET /rpc/search_posts?_query=...)
CREATE OR REPLACE FUNCTION api.search_posts(_query text DEFAULT '') RETURNS "text/html" AS $$
DECLARE
  v_query  text    := trim(COALESCE(_query, ''));
  v_tsq    tsquery := websearch_to_tsquery('english', v_query);
  v_results text;
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;

  IF v_query = '' THEN
    RETURN $empty$
      <div class="text-center py-16 text-slate-400 text-sm">Start typing to search posts.</div>
    $empty$;
  END IF;

  SELECT COALESCE(
    string_agg(
      FORMAT($row$
        <a href="/rpc/posts?_id=%1$s" class="block group" hx-boost="false">
          <div class="bg-white rounded-lg border border-slate-200 px-5 py-4 hover:border-indigo-300 hover:shadow-sm transition-all">
            <div class="flex items-start justify-between gap-6">
              <div class="min-w-0 flex-1">
                <p class="font-semibold text-slate-800 group-hover:text-indigo-600 transition-colors">%2$s</p>
                <p class="text-slate-500 text-sm mt-1 leading-relaxed line-clamp-2">%3$s</p>
              </div>
              <div class="shrink-0 text-right text-xs text-slate-400 mt-0.5">
                <p>%4$s</p>
                <p class="mt-0.5">%5$s</p>
              </div>
            </div>
          </div>
        </a>
      $row$,
      r.id,
      r.title_hl,
      r.snippet,
      to_char(r.created_at, 'YYYY/MM/DD'),
      COALESCE(api.sanitize_html(r.username), '—')
      ),
      ''
      ORDER BY r.rank DESC
    ),
    FORMAT($nf$
      <div class="text-center py-16">
        <p class="text-slate-500 text-sm">No posts found for <span class="font-medium text-slate-700">"%1$s"</span>.</p>
      </div>
    $nf$, api.sanitize_html(v_query))
  ) INTO v_results
  FROM (
    SELECT
      p.id, p.created_at,
      u.username,
      ts_rank(p.search_vector, v_tsq) + similarity(p.title, v_query) * 0.3 AS rank,
      REPLACE(REPLACE(
        ts_headline('english', p.title, v_tsq,
          'StartSel=##S##, StopSel=##E##, HighlightAll=true, MaxWords=50, MinWords=1'),
        '##S##', '<mark class="bg-amber-100 text-amber-900 font-medium px-0.5 rounded">'),
        '##E##', '</mark>') AS title_hl,
      CASE
        WHEN length(COALESCE(p.content, '')) <= 200
        THEN
          REPLACE(REPLACE(
            ts_headline('english', COALESCE(p.content, ''), v_tsq,
              'MaxWords=30, StartSel=##S##, StopSel=##E##, HighlightAll=true'),
            '##S##', '<mark class="bg-amber-100 text-amber-900 font-medium px-0.5 rounded">'),
            '##E##', '</mark>')
        ELSE
          '<span class="text-slate-300">…</span> ' ||
          REPLACE(REPLACE(REPLACE(
            ts_headline('english', p.content, v_tsq,
              'MaxFragments=2, FragmentDelimiter=##D##, MaxWords=12, MinWords=6, StartSel=##S##, StopSel=##E##'),
            '##S##', '<mark class="bg-amber-100 text-amber-900 font-medium px-0.5 rounded">'),
            '##E##', '</mark>'),
            '##D##', ' <span class="text-slate-300">…</span> ') ||
          ' <span class="text-slate-300">…</span>'
      END AS snippet
    FROM api.posts p
    LEFT JOIN api.users u ON u.id = p.user_id
    WHERE
      p.search_vector @@ v_tsq
      OR similarity(p.title, v_query) > 0.2
      OR p.title ILIKE '%' || v_query || '%'
    ORDER BY rank DESC
    LIMIT 20
  ) r;

  RETURN v_results;
END;
$$ LANGUAGE plpgsql STABLE;

-- Search page (GET /rpc/posts_search)
CREATE OR REPLACE FUNCTION api.posts_search() RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  RETURN api.layout('Search', $body$
    <div class="mb-8">
      <h1 class="text-2xl font-bold text-slate-800">Search</h1>
      <p class="text-slate-500 text-sm mt-1">Find posts by title or content</p>
    </div>

    <div class="bg-white rounded-lg shadow-sm border border-slate-200 p-4 mb-6">
      <div class="relative">
        <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3.5">
          <svg class="h-5 w-5 text-slate-400" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20" fill="currentColor">
            <path fill-rule="evenodd" d="M9 3.5a5.5 5.5 0 1 0 0 11 5.5 5.5 0 0 0 0-11ZM2 9a7 7 0 1 1 12.452 4.391l3.328 3.329a.75.75 0 1 1-1.06 1.06l-3.329-3.328A7 7 0 0 1 2 9Z" clip-rule="evenodd"/>
          </svg>
        </div>
        <input
          type="search"
          name="_query"
          placeholder="Search posts by title or content…"
          autofocus
          autocomplete="off"
          hx-get="/rpc/search_posts"
          hx-trigger="input changed delay:300ms"
          hx-target="#search-results"
          hx-sync="this:replace"
          hx-indicator="#search-spinner"
          class="w-full pl-10 pr-10 py-2.5 border border-slate-300 rounded-md text-sm text-slate-800 placeholder-slate-400 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent">
        <div id="search-spinner" class="htmx-indicator absolute inset-y-0 right-0 flex items-center pr-3.5 pointer-events-none">
          <svg class="animate-spin h-4 w-4 text-indigo-500" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
            <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
            <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
          </svg>
        </div>
      </div>
    </div>

    <div id="search-results" class="flex flex-col gap-2">
      <div class="text-center py-16 text-slate-400 text-sm">Start typing to search posts.</div>
    </div>
  $body$);
END;
$$ LANGUAGE plpgsql;

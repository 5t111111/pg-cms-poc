-- Edit post form (GET /rpc/posts_edit?_id=N)
CREATE OR REPLACE FUNCTION api.posts_edit(_id int) RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  RETURN COALESCE(
    (SELECT api.layout('Edit Post', FORMAT($body$
      <div class="mb-8">
        <a href="/rpc/posts?_id=%1$s" class="text-sm text-slate-500 hover:text-slate-700 transition-colors">← Back to Post</a>
      </div>
      <div>
        <div class="mb-6">
          <h1 class="text-2xl font-bold text-slate-800">Edit Post</h1>
          <p class="text-slate-500 text-sm mt-1">Update the title and content of this article</p>
        </div>
        <div class="bg-white rounded-lg shadow-sm border border-slate-200 p-6">
          <form hx-post="/rpc/update_post" hx-target="#error-area">
            <input type="hidden" name="_id" value="%1$s">
            <p class="text-red-600 text-sm min-h-5 mb-4" id="error-area"></p>
            <div class="flex flex-col gap-5">
              <div class="flex flex-col gap-1.5">
                <label for="post-title" class="text-sm font-medium text-slate-700">Title</label>
                <input type="text" id="post-title" name="_title" required
                  value="%2$s"
                  class="border border-slate-300 rounded-md px-3 py-2 text-sm text-slate-800 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent">
              </div>
              <div class="flex flex-col gap-1.5">
                <label for="post-content" class="text-sm font-medium text-slate-700">Content</label>
                <textarea id="post-content" name="_content" rows="12" required
                  class="border border-slate-300 rounded-md px-3 py-2 text-sm text-slate-800 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent resize-y">%3$s</textarea>
              </div>
              <div class="flex gap-3 pt-1">
                <button type="submit"
                  class="bg-indigo-600 hover:bg-indigo-700 text-white text-sm font-medium px-5 py-2 rounded-md transition-colors">
                  Save Changes
                </button>
                <a href="/rpc/posts?_id=%1$s" hx-target="body"
                  class="bg-white hover:bg-slate-50 text-slate-600 text-sm font-medium px-5 py-2 rounded-md border border-slate-300 transition-colors">
                  Cancel
                </a>
              </div>
            </div>
          </form>
        </div>
      </div>
    $body$,
    p.id,
    api.sanitize_html(p.title),
    api.sanitize_html(COALESCE(p.content, ''))
    ))
    FROM api.posts p WHERE p.id = _id),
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

-- Update post action (POST /rpc/update_post)
CREATE OR REPLACE FUNCTION api.update_post(_id int, _title text, _content text) RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  UPDATE api.posts SET title = _title, content = _content WHERE id = _id;
  PERFORM set_config('response.headers',
    '[{"HX-Redirect": "/rpc/posts?_id=' || _id || '"}]', true);
  RETURN '';
EXCEPTION
  WHEN others THEN
    RAISE NOTICE 'An error occurred: %', SQLERRM;
    RETURN 'An error occurred.';
END;
$$ LANGUAGE plpgsql;

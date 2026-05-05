-- New post form (GET /rpc/posts_new)
CREATE OR REPLACE FUNCTION api.posts_new() RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  RETURN api.layout('New Post', $body$
    <div class="mb-8">
      <a href="/rpc/posts" class="text-sm text-slate-500 hover:text-slate-700 transition-colors">← Back to Posts</a>
    </div>
    <div>
      <div class="mb-6">
        <h1 class="text-2xl font-bold text-slate-800">New Post</h1>
        <p class="text-slate-500 text-sm mt-1">Create and publish a new article</p>
      </div>
      <div class="bg-white rounded-lg shadow-sm border border-slate-200 p-6">
        <form hx-post="/rpc/add_post" hx-target="#error-area">
          <p class="text-red-600 text-sm min-h-5 mb-4" id="error-area"></p>
          <div class="flex flex-col gap-5">
            <div class="flex flex-col gap-1.5">
              <label for="post-title" class="text-sm font-medium text-slate-700">Title</label>
              <input type="text" id="post-title" name="_title" placeholder="Enter post title" required autofocus
                class="border border-slate-300 rounded-md px-3 py-2 text-sm text-slate-800 placeholder-slate-400 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent">
            </div>
            <div class="flex flex-col gap-1.5">
              <label for="post-content" class="text-sm font-medium text-slate-700">Content</label>
              <textarea id="post-content" name="_content" rows="8" placeholder="Write your content here..." required
                class="border border-slate-300 rounded-md px-3 py-2 text-sm text-slate-800 placeholder-slate-400 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent resize-y"></textarea>
            </div>
            <div class="flex gap-3 pt-1">
              <button type="submit"
                class="bg-indigo-600 hover:bg-indigo-700 text-white text-sm font-medium px-5 py-2 rounded-md transition-colors">
                Publish Post
              </button>
              <a href="/rpc/posts" hx-target="body"
                class="bg-white hover:bg-slate-50 text-slate-600 text-sm font-medium px-5 py-2 rounded-md border border-slate-300 transition-colors">
                Cancel
              </a>
            </div>
          </div>
        </form>
      </div>
    </div>
  $body$);
END;
$$ LANGUAGE plpgsql;

-- Create post action (POST /rpc/add_post)
CREATE OR REPLACE FUNCTION api.add_post(_title text, _content text) RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  INSERT INTO api.posts(title, content, user_id) VALUES (_title, _content, api.current_user_id());
  PERFORM set_config('response.headers', '[{"HX-Redirect": "/rpc/posts"}]', true);
  RETURN '';
EXCEPTION
  WHEN others THEN
    RAISE NOTICE 'An error occurred: %', SQLERRM;
    RETURN 'An error occurred.';
END;
$$ LANGUAGE plpgsql;

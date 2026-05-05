CREATE OR REPLACE FUNCTION api.add_post(_title text, _content text) RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  INSERT INTO api.posts(title, content) VALUES (_title, _content);
  PERFORM set_config('response.headers', '[{"HX-Redirect": "/rpc/posts"}]', true);
  RETURN '';
EXCEPTION
  WHEN others THEN
    RAISE NOTICE 'An error occurred: %', SQLERRM;
    RETURN 'An error occurred.';
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION api.posts_new() RETURNS "text/html" AS $$
BEGIN
  IF NOT api.require_auth() THEN RETURN ''; END IF;
  RETURN api.layout('Create Post', $body$
    <div class="max-w-lg">
      <h2 class="text-2xl font-bold text-gray-800 mb-6">Create a New Post</h2>
      <form hx-post="/rpc/add_post" hx-trigger="submit" hx-on="htmx:afterRequest: this.reset()" hx-target="#response-area"
        class="bg-white rounded-lg shadow p-6 flex flex-col gap-4">
        <p class="text-green-600 text-sm" id="response-area"></p>
        <div class="flex flex-col gap-1">
          <label for="post-title" class="text-sm font-medium text-gray-700">Title</label>
          <input type="text" id="post-title" name="_title" placeholder="Enter post title" required
            class="border border-gray-300 rounded px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500">
        </div>
        <div class="flex flex-col gap-1">
          <label for="post-content" class="text-sm font-medium text-gray-700">Content</label>
          <textarea id="post-content" name="_content" rows="4" placeholder="Enter post content" required
            class="border border-gray-300 rounded px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500"></textarea>
        </div>
        <button type="submit"
          class="bg-blue-600 text-white px-4 py-2 rounded hover:bg-blue-700 text-sm font-medium self-start">
          Save Post
        </button>
      </form>
    </div>
  $body$);
END;
$$ LANGUAGE plpgsql;

-- Login page (GET /rpc/login, no args)
CREATE OR REPLACE FUNCTION api.login() RETURNS "text/html" AS $$
  SELECT api.layout('Login', $body$
    <div class="max-w-sm mx-auto">
      <h2 class="text-2xl font-bold text-gray-800 mb-6">Login</h2>
      <form hx-post="/rpc/login" hx-target="#error-area"
        class="bg-white rounded-lg shadow p-6 flex flex-col gap-4">
        <p class="text-red-600 text-sm min-h-5" id="error-area"></p>
        <div class="flex flex-col gap-1">
          <label for="username" class="text-sm font-medium text-gray-700">Username</label>
          <input type="text" id="username" name="_username" required autofocus
            class="border border-gray-300 rounded px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500">
        </div>
        <div class="flex flex-col gap-1">
          <label for="password" class="text-sm font-medium text-gray-700">Password</label>
          <input type="password" id="password" name="_password" required
            class="border border-gray-300 rounded px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-blue-500">
        </div>
        <button type="submit"
          class="bg-blue-600 text-white px-4 py-2 rounded hover:bg-blue-700 text-sm font-medium">
          Login
        </button>
      </form>
    </div>
  $body$);
$$ LANGUAGE sql;

-- Login action (POST /rpc/login, with args)
CREATE OR REPLACE FUNCTION api.login(_username text, _password text) RETURNS "text/html" AS $$
DECLARE
  v_user_id int;
  v_token   text;
BEGIN
  SELECT id INTO v_user_id
  FROM api.users
  WHERE username = _username
    AND password_hash = crypt(_password || COALESCE(current_setting('app.secret', true), ''), password_hash);

  IF v_user_id IS NULL THEN
    RETURN '<p>Invalid username or password.</p>';
  END IF;

  v_token := gen_random_uuid()::text;
  INSERT INTO api.sessions (key, value, expires_at)
  VALUES (v_token, jsonb_build_object('user_id', v_user_id), NOW() + INTERVAL '24 hours');

  PERFORM set_config('response.headers',
    '[{"Set-Cookie": "session=' || v_token || '; HttpOnly; Path=/; Max-Age=86400; SameSite=Lax"}, {"HX-Redirect": "/rpc/posts"}]',
    true);

  RETURN '';
END;
$$ LANGUAGE plpgsql;

-- Logout action: deletes session and clears cookie
CREATE OR REPLACE FUNCTION api.logout() RETURNS "text/html" AS $$
BEGIN
  DELETE FROM api.sessions WHERE key = api.session_token();

  PERFORM set_config('response.headers',
    '[{"Set-Cookie": "session=; HttpOnly; Path=/; Max-Age=0; SameSite=Lax"}, {"HX-Redirect": "/rpc/login"}]',
    true);

  RETURN '';
END;
$$ LANGUAGE plpgsql;

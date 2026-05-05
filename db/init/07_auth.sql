-- Login page (GET /rpc/login, no args)
CREATE OR REPLACE FUNCTION api.login() RETURNS "text/html" AS $$
  SELECT api.layout('Login', $body$
    <div class="w-full max-w-sm">
      <div class="mb-8 text-center">
        <h1 class="text-2xl font-bold text-white mb-1">PG CMS PoC</h1>
        <p class="text-slate-400 text-sm">Sign in to your account</p>
      </div>
      <div class="bg-white rounded-xl shadow-2xl p-8">
        <form hx-post="/rpc/login" hx-target="#error-area" class="flex flex-col gap-5">
          <p class="text-red-600 text-sm min-h-5 -mb-1" id="error-area"></p>
          <div class="flex flex-col gap-1.5">
            <label for="username" class="text-sm font-medium text-slate-700">Username</label>
            <input type="text" id="username" name="_username" required autofocus
              class="border border-slate-300 rounded-md px-3 py-2 text-sm text-slate-800 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent">
          </div>
          <div class="flex flex-col gap-1.5">
            <label for="password" class="text-sm font-medium text-slate-700">Password</label>
            <input type="password" id="password" name="_password" required
              class="border border-slate-300 rounded-md px-3 py-2 text-sm text-slate-800 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent">
          </div>
          <button type="submit"
            class="bg-indigo-600 hover:bg-indigo-700 text-white text-sm font-semibold px-4 py-2.5 rounded-md transition-colors mt-1">
            Sign in
          </button>
        </form>
      </div>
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

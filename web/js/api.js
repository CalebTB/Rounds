/* roundsapp.net: one way to ask Supabase anything (Sprint 18 Part B), with fetch and no library
   (the plan's Decided, Dec 10). Every answer is read as JSON. A request that fails, times out or
   is refused rejects with an ApiError that carries its status and the server's error code, so a
   page decides what to say from that and nothing else. */
(function (R) {
  'use strict';

  function ApiError(status, code, body) {
    this.name = 'ApiError';
    this.status = status;   // 0 when the request never got an answer
    this.code = code || ''; // a SQLSTATE (RD047), an Auth code (otp_expired) or a function's (too_many_events)
    this.body = body || null;
    this.message = 'request failed: ' + status + ' ' + this.code;
  }
  ApiError.prototype = Object.create(Error.prototype);

  // The error code wherever the server put it: PostgREST's code, Auth's error_code, a function's error.
  function codeOf(body) {
    if (!body || typeof body !== 'object') { return ''; }
    // Auth's own "code" is the HTTP status, so its error_code comes first.
    if (body.error_code) { return String(body.error_code); }
    if (typeof body.code === 'string') { return body.code; }
    return typeof body.error === 'string' ? body.error : '';
  }

  // request(method, path, { body, token, headers }): path is from the project's root,
  // such as '/rest/v1/rpc/my_one_offs' or '/auth/v1/otp'.
  function request(method, path, options) {
    options = options || {};
    var headers = { Accept: 'application/json' };
    // Auth and the REST API need the key. An Edge Function doesn't, and its CORS answer names the
    // headers it takes (HOST_HEADERS in supabase/functions/host): with one more, the browser
    // never sends the request.
    if (path.indexOf('/functions/') !== 0) { headers.apikey = R.config.supabaseKey; }
    if (options.body !== undefined) { headers['Content-Type'] = 'application/json'; }
    if (options.token) { headers.Authorization = 'Bearer ' + options.token; }
    Object.keys(options.headers || {}).forEach(function (key) { headers[key] = options.headers[key]; });

    var controller = 'AbortController' in window ? new window.AbortController() : null;
    var timer = controller ? window.setTimeout(function () { controller.abort(); }, R.config.requestMs) : null;
    var init = { method: method, headers: headers, signal: controller ? controller.signal : undefined };
    if (options.body !== undefined) { init.body = JSON.stringify(options.body); }

    return window.fetch(R.config.supabaseUrl + path, init).then(function (response) {
      window.clearTimeout(timer);
      return response.text().then(function (text) {
        var body = null;
        try { body = text ? JSON.parse(text) : null; } catch (e) { body = null; }
        if (!response.ok) { throw new ApiError(response.status, codeOf(body), body); }
        return body;
      });
    }, function () {
      window.clearTimeout(timer);
      throw new ApiError(0, 'unreachable');
    });
  }

  R.api = { request: request, ApiError: ApiError };
})(window.Rounds);

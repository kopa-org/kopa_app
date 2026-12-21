import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Base URL the screen tests point the app at. Nothing is ever sent there:
/// every request is answered by [FakeBackend].
const fakeApiBaseUrl = 'https://api.kopa.test/api';

typedef FakeHandler = Object? Function(http.Request request);

/// An in-memory API for screen tests.
///
/// Routes are matched on method and on the path below [fakeApiBaseUrl], with
/// `:name` segments matching any value, e.g. `GET /match/details/:id`. A
/// handler returns the decoded JSON body, or an [http.Response] for full
/// control over the status code.
///
/// A request with no matching route gets a 404 and is recorded in
/// [unhandled]. Screen tests fail on unhandled requests, so a screen that
/// starts calling a new endpoint is noticed here, rather than silently
/// rendering its error state into a layout baseline.
class FakeBackend {
  final _routes = <_Route>[];

  /// Every request the app made, in order, as `METHOD /path?query`.
  final requests = <String>[];

  /// Requests no route answered, as `METHOD /path`.
  final unhandled = <String>[];

  /// Handlers that threw, as `METHOD /path: error`. The request gets a 500.
  final handlerErrors = <String>[];

  late final http.Client client = MockClient(_handle);

  void reset() {
    _routes.clear();
    requests.clear();
    unhandled.clear();
    handlerErrors.clear();
  }

  void get(String path, FakeHandler handler) => _on('GET', path, handler);
  void post(String path, FakeHandler handler) => _on('POST', path, handler);
  void patch(String path, FakeHandler handler) => _on('PATCH', path, handler);
  void delete(String path, FakeHandler handler) => _on('DELETE', path, handler);

  /// A literal path beats one with `:params` (`/match/summaries` before
  /// `/match/:id`); otherwise later registrations win, so a test can
  /// override one default fixture.
  void _on(String method, String path, FakeHandler handler) {
    _routes.insert(0, _Route(method, path, handler));
  }

  Future<http.Response> _handle(http.Request request) async {
    final path = _apiPath(request.url);
    final query = request.url.hasQuery ? '?${request.url.query}' : '';
    requests.add('${request.method} $path$query');

    _Route? route;
    for (final candidate in _routes) {
      if (!candidate.matches(request.method, path)) continue;
      if (route == null || candidate.params < route.params) route = candidate;
    }
    if (route == null) {
      unhandled.add('${request.method} $path');
      return http.Response('{"error":"not faked"}', 404);
    }

    final Object? result;
    try {
      result = route.handler(request);
    } catch (error) {
      handlerErrors.add('${request.method} $path: $error');
      return http.Response('{"error":"fake handler failed"}', 500);
    }
    if (result is http.Response) return result;
    return http.Response(
      jsonEncode(result),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  static String _apiPath(Uri url) {
    final base = Uri.parse(fakeApiBaseUrl).path;
    final path = url.path;
    return path.startsWith(base) ? path.substring(base.length) : path;
  }
}

class _Route {
  _Route(this.method, String pattern, this.handler)
      : _segments = _split(pattern);

  final String method;
  final List<String> _segments;
  final FakeHandler handler;

  /// How many segments are `:params`; fewer means more specific.
  int get params => _segments.where((s) => s.startsWith(':')).length;

  bool matches(String requestMethod, String path) {
    if (requestMethod != method) return false;
    final segments = _split(path);
    if (segments.length != _segments.length) return false;
    for (var i = 0; i < segments.length; i++) {
      if (_segments[i].startsWith(':')) continue;
      if (_segments[i] != segments[i]) return false;
    }
    return true;
  }

  static List<String> _split(String path) =>
      path.split('/').where((segment) => segment.isNotEmpty).toList();
}

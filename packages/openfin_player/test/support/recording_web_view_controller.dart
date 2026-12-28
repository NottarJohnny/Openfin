import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Lightweight recording test double for [WebViewController] capturing
/// `loadRequest` URIs and HTTP headers without allocating a host WebView.
final class RecordingWebViewController extends Fake
    implements WebViewController {
  /// Recorded URLs passed to [loadRequest].
  final List<Uri> loadedUris = <Uri>[];

  /// Recorded header maps passed to [loadRequest].
  final List<Map<String, String>> loadedHeaders = <Map<String, String>>[];

  /// Recorded JavaScript snippets executed via [runJavaScript].
  final List<String> executedScripts = <String>[];

  @override
  Future<void> loadRequest(
    Uri uri, {
    LoadRequestMethod method = LoadRequestMethod.get,
    Map<String, String> headers = const <String, String>{},
    Object? body,
  }) async {
    loadedUris.add(uri);
    loadedHeaders.add(Map<String, String>.from(headers));
  }

  @override
  Future<void> runJavaScript(String javaScript) async {
    executedScripts.add(javaScript);
  }

  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {}
}

import 'package:dio/dio.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:venera_lite/foundation/app.dart';
import 'package:venera_lite/foundation/appdata.dart';
import 'package:venera_lite/foundation/consts.dart';
import 'package:venera_lite/foundation/log.dart';
import 'package:venera_lite/pages/webview.dart';
import 'package:venera_lite/utils/ext.dart';

import 'cookie_jar.dart';

class CloudflareException implements DioException {
  final String url;

  CloudflareException(this.url);

  @override
  String toString() {
    return "CloudflareException: $url";
  }

  static CloudflareException? fromString(String message) {
    var match = RegExp(r"CloudflareException: (.+)").firstMatch(message);
    if (match == null) return null;
    return CloudflareException(match.group(1)!);
  }

  @override
  DioException copyWith(
      {RequestOptions? requestOptions,
      Response<dynamic>? response,
      DioExceptionType? type,
      Object? error,
      StackTrace? stackTrace,
      String? message}) {
    return this;
  }

  @override
  Object? get error => this;

  @override
  String? get message => toString();

  @override
  RequestOptions get requestOptions => RequestOptions();

  @override
  Response? get response => null;

  @override
  StackTrace get stackTrace => StackTrace.empty;

  @override
  DioExceptionType get type => DioExceptionType.badResponse;

  @override
  DioExceptionReadableStringBuilder? stringBuilder;
}

class CloudflareInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.headers['cookie'].toString().contains('cf_clearance')) {
      options.headers['user-agent'] = appdata.implicitData['ua'] ?? webUA;
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 403) {
      handler.next(_check(err.response!) ?? err);
    } else {
      handler.next(err);
    }
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (response.statusCode == 403) {
      var err = _check(response);
      if (err != null) {
        handler.reject(err);
        return;
      }
    }
    handler.next(response);
  }

  CloudflareException? _check(Response response) {
    if (response.headers['cf-mitigated']?.firstOrNull == "challenge") {
      return CloudflareException(response.requestOptions.uri.toString());
    }
    return null;
  }
}

void passCloudflare(CloudflareException e, void Function() onFinished) async {
  var url = e.url;
  var uri = Uri.parse(url);

  bool success = false;
  void check(InAppWebViewController controller) async {
    var head = await controller.evaluateJavascript(
        source: "document.head.innerHTML") as String;
    var body = await controller.evaluateJavascript(
        source: "document.body.innerHTML") as String;
    Log.info("Cloudflare", "Checking head: $head");
    var isChallenging = head.contains('#challenge-success-text') ||
        head.contains("#challenge-error-text") ||
        head.contains("#challenge-form") ||
        body.contains("challenge-platform") ||
        body.contains("window._cf_chl_opt");
    if (!isChallenging) {
      Log.info(
        "Cloudflare",
        "Cloudflare is passed due to there is no challenge css",
      );
      var ua = await controller.getUA();
      if (ua != null) {
        appdata.implicitData['ua'] = ua;
        appdata.writeImplicitData();
      }
      var cookies = await controller.getCookies(url) ?? [];
      if (cookies.firstWhereOrNull(
              (element) => element.name == 'cf_clearance') ==
          null) {
        return;
      }
      SingleInstanceCookieJar.instance?.saveFromResponse(uri, cookies);
      if (!success) {
        App.rootPop();
        success = true;
      }
    }
  }

  await App.rootContext.to(
    () => AppWebview(
      initialUrl: url,
      singlePage: true,
      onTitleChange: (title, controller) async {
        check(controller);
      },
      onLoadStop: (controller) async {
        check(controller);
      },
      onStarted: (controller) async {
        var ua = await controller.getUA();
        if (ua != null) {
          appdata.implicitData['ua'] = ua;
          appdata.writeImplicitData();
        }
        var cookies = await controller.getCookies(url) ?? [];
        SingleInstanceCookieJar.instance?.saveFromResponse(uri, cookies);
      },
    ),
  );
  onFinished();
}

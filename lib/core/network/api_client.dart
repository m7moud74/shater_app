import 'package:dio/dio.dart';

import 'api_exception.dart';

/// Thin wrapper around Dio that:
///  * attaches the bearer token,
///  * refreshes it once (single-flight) on a 401 and retries the request,
///  * converts every failure into [ApiException].
class ApiClient {
  ApiClient({required String baseUrl})
    : _dio = Dio(
        BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 20),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      ) {
    _dio.interceptors.add(InterceptorsWrapper(onError: _handleError));
  }

  final Dio _dio;

  /// Supplies the current access token.
  String? Function()? tokenProvider;

  /// Refreshes the session. Returns `true` when a new token is available.
  Future<bool> Function()? refreshHandler;

  /// Called when refreshing failed and the session is gone.
  void Function()? onUnauthorized;

  Future<bool>? _refreshing;

  String get baseUrl => _dio.options.baseUrl;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool noAuth = false,
    bool noRefresh = false,
  }) {
    return _request<T>(
      () => _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: _options(noAuth: noAuth, noRefresh: noRefresh),
      ),
    );
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool noAuth = false,
    bool noRefresh = false,
  }) {
    return _request<T>(
      () => _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: _options(noAuth: noAuth, noRefresh: noRefresh),
      ),
    );
  }

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    bool noAuth = false,
    bool noRefresh = false,
  }) {
    return _request<T>(
      () => _dio.put<T>(
        path,
        data: data,
        options: _options(noAuth: noAuth, noRefresh: noRefresh),
      ),
    );
  }

  Future<Response<T>> _request<T>(Future<Response<T>> Function() send) async {
    try {
      return await send();
    } on DioException catch (exception) {
      throw ApiException.fromDio(exception);
    }
  }

  Options _options({required bool noAuth, required bool noRefresh}) {
    final token = noAuth ? null : tokenProvider?.call();
    return Options(
      headers: {
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
      extra: {if (noRefresh) _noRefreshKey: true},
    );
  }

  static const String _noRefreshKey = 'shater.noRefresh';

  Future<void> _handleError(
    DioException exception,
    ErrorInterceptorHandler handler,
  ) async {
    final request = exception.requestOptions;
    final isUnauthorized = exception.response?.statusCode == 401;
    final skipRefresh = request.extra[_noRefreshKey] == true;

    if (!isUnauthorized || skipRefresh || refreshHandler == null) {
      handler.next(exception);
      return;
    }

    final refreshed = await (_refreshing ??= _runRefresh());
    if (!refreshed) {
      onUnauthorized?.call();
      handler.next(exception);
      return;
    }

    try {
      final token = tokenProvider?.call();
      final headers = Map<String, dynamic>.from(request.headers);
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
      final response = await _dio.fetch<dynamic>(
        request.copyWith(headers: headers),
      );
      handler.resolve(response);
    } on DioException catch (retryException) {
      handler.next(retryException);
    }
  }

  Future<bool> _runRefresh() async {
    try {
      return await refreshHandler!.call();
    } finally {
      _refreshing = null;
    }
  }
}

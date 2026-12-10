import 'package:dio/dio.dart';

/// Normalised error thrown by [ApiClient].
class ApiException implements Exception {
  ApiException({
    this.statusCode,
    this.code,
    required this.message,
    this.validationErrors = const {},
  });

  /// HTTP status, or `null` when the request never reached the server.
  final int? statusCode;

  /// Stable backend error code (ProblemDetails `title`, e.g. `Auth.EmailNotVerified`).
  final String? code;

  final String message;

  /// Field-level validation errors returned by ASP.NET Core model binding.
  final Map<String, List<String>> validationErrors;

  bool get isNetworkError => statusCode == null;

  bool get isUnauthorized => statusCode == 401;

  String? get firstValidationError {
    for (final values in validationErrors.values) {
      if (values.isNotEmpty) return values.first;
    }
    return null;
  }

  factory ApiException.fromDio(DioException exception) {
    final response = exception.response;
    final status = response?.statusCode;
    final data = response?.data;

    var code = <String?>[];
    String? message;
    var validationErrors = <String, List<String>>{};

    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map) {
        validationErrors = errors.map(
          (key, value) => MapEntry(
            key.toString(),
            value is List
                ? value.map((item) => item.toString()).toList()
                : <String>[value.toString()],
          ),
        );
      }

      code = [data['title']?.toString(), data['code']?.toString()];
      message = data['detail']?.toString() ?? data['message']?.toString();
    }

    if (message == null || message.isEmpty) {
      switch (exception.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          message = 'The server took too long to respond. Please try again.';
        case DioExceptionType.connectionError:
          message =
              'Could not reach Shater. Check your connection and try again.';
        case DioExceptionType.cancel:
          message = 'The request was cancelled.';
        default:
          message = 'Something went wrong. Please try again.';
      }
    }

    // Model-binding failures come back as "One or more validation errors
    // occurred."; surface the first concrete field message instead.
    String? firstFieldError;
    for (final values in validationErrors.values) {
      for (final value in values) {
        if (value.isNotEmpty) {
          firstFieldError = value;
          break;
        }
      }
      if (firstFieldError != null) break;
    }
    if (firstFieldError != null &&
        (message.isEmpty ||
            message == 'One or more validation errors occurred.')) {
      message = firstFieldError;
    }

    String? errorCode;
    for (final candidate in code) {
      if (candidate != null && candidate.isNotEmpty) {
        errorCode = candidate;
        break;
      }
    }

    return ApiException(
      statusCode: status,
      code: errorCode,
      message: message,
      validationErrors: validationErrors,
    );
  }

  @override
  String toString() => message;
}

class PaginationConfig {
  static const int defaultLimit = 20;
  static const int maxRetries = 3;
  static const Duration requestTimeout = Duration(seconds: 10);
  static const Duration retryDelay = Duration(seconds: 1);
}
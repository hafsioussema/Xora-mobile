import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:logger/logger.dart';
import 'local_storage_service.dart';

/// Isolated API client for the AI Trading Assistant backend (FastAPI).
/// This service is intentionally separated from [ApiService] so existing
/// modules keep their current behavior and base URL.
class TradingApiService {
  static final TradingApiService _instance = TradingApiService._internal();

  final Logger _logger = Logger();
  final LocalStorageService _storageService = LocalStorageService();
  late final Dio _dio;
  late String _baseUrl;
  late List<String> _baseUrlCandidates;

  String get baseUrl => _baseUrl;

  factory TradingApiService() => _instance;

  TradingApiService._internal() {
    _setupDio();
  }

  void _setupDio() {
    _baseUrlCandidates = _resolveBaseUrlCandidates();
    _baseUrl = _baseUrlCandidates.first;
    _logger
        .i('Trading API Base URL candidates: ${_baseUrlCandidates.join(' ')}');
    _logger.i('Trading API Base URL: $baseUrl');
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 6),
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storageService.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
            options.headers['X-Auth-Token'] = token;
          }
          return handler.next(options);
        },
        onError: (error, handler) async {
          _logger.e(
            'Trading API error [${error.type}] on ${error.requestOptions.method} ${error.requestOptions.baseUrl}${error.requestOptions.path}: ${error.message}',
          );

          if (_isRecoverableNetworkError(error) &&
              error.requestOptions.extra['_base_url_retry'] != true) {
            final recovered = await _retryWithAlternateBaseUrl(error);
            if (recovered != null) {
              return handler.resolve(recovered);
            }
          }

          return handler.next(error);
        },
      ),
    );
  }

  bool _isRecoverableNetworkError(DioException error) {
    return error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout;
  }

  Future<Response<dynamic>?> _retryWithAlternateBaseUrl(
      DioException error) async {
    final current = _dio.options.baseUrl;
    final alternates =
        _baseUrlCandidates.where((candidate) => candidate != current).toList();

    for (final candidate in alternates) {
      try {
        final request = error.requestOptions;
        final retried = request.copyWith(
          baseUrl: candidate,
          extra: {
            ...request.extra,
            '_base_url_retry': true,
          },
        );
        final response = await _dio.fetch<dynamic>(retried);
        _dio.options.baseUrl = candidate;
        _baseUrl = candidate;
        _logger.w('Switched Trading API Base URL to fallback: $candidate');
        return response;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  List<String> _resolveBaseUrlCandidates() {
    final candidates = <String>[];

    String normalize(String value) {
      final parsed = Uri.tryParse(value);
      if (parsed == null || parsed.host.isEmpty) return value;
      final normalizedPath = parsed.path.isEmpty ? '/' : parsed.path;
      final normalized = parsed.replace(path: normalizedPath);
      return normalized.toString().replaceAll(RegExp(r'/$'), '');
    }

    void addCandidate(String? value) {
      final v = value?.trim();
      if (v == null || v.isEmpty) return;
      final normalized = normalize(v);
      if (!candidates.contains(normalized)) {
        candidates.add(normalized);
      }
    }

    final tradingFromEnv = dotenv.env['TRADING_API_BASE_URL']?.trim();
    final androidOverride = dotenv.env['TRADING_API_BASE_URL_ANDROID']?.trim();

    final authApi = dotenv.env['API_BASE_URL']?.trim();
    String? derivedFromAuth;
    if (authApi != null && authApi.isNotEmpty) {
      final parsed = Uri.tryParse(authApi);
      if (parsed != null && parsed.host.isNotEmpty) {
        final scheme = parsed.scheme.isNotEmpty ? parsed.scheme : 'http';
        derivedFromAuth = '$scheme://${parsed.host}:8001';
      }
    }

    if (kIsWeb) {
      addCandidate(tradingFromEnv);
      addCandidate(derivedFromAuth);
      addCandidate('http://localhost:8001');
      addCandidate('http://127.0.0.1:8001');
      return candidates;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      addCandidate(androidOverride);
      addCandidate('http://10.0.2.2:8001');
      addCandidate('http://10.0.3.2:8001');
      addCandidate('http://127.0.0.1:8001');
      addCandidate('http://localhost:8001');
      addCandidate(tradingFromEnv);
      addCandidate(derivedFromAuth);
      return candidates;
    }

    addCandidate(tradingFromEnv);
    addCandidate(derivedFromAuth);
    addCandidate('http://localhost:8001');
    addCandidate('http://127.0.0.1:8001');
    return candidates;
  }

  bool _shouldSendUserId(String? userId) {
    return userId != null && userId.trim().isNotEmpty && userId != 'default';
  }

  String _encodeSymbol(String symbol) {
    return Uri.encodeComponent(symbol);
  }

  Exception _handleError(DioException error) {
    if (error.response != null) {
      final data = error.response?.data;
      String message = 'Trading API error';
      if (data is Map && data['detail'] != null) {
        message = data['detail'].toString();
      } else if (data is Map && data['message'] != null) {
        message = data['message'].toString();
      } else if (data is String && data.trim().isNotEmpty) {
        message = data;
      } else if (error.response?.statusCode != null) {
        message = 'Trading API HTTP ${error.response?.statusCode}';
      }
      return Exception(message);
    }

    if (error.type == DioExceptionType.connectionTimeout) {
      return Exception('Trading API connection timeout to $baseUrl');
    }
    if (error.type == DioExceptionType.receiveTimeout) {
      return Exception('Trading API receive timeout');
    }

    return Exception(error.message ?? 'Unknown trading API error');
  }

  // ===== Health =====
  Future<Map<String, dynamic>?> healthCheck() async {
    try {
      final response = await _dio.get('/');
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {'ok': true};
    } on DioException {
      return null;
    }
  }

  // ===== Market data =====
  Future<List<dynamic>> getCandles({
    String symbol = 'HBAR/USDT',
    String timeframe = '1h',
    int limit = 200,
  }) async {
    try {
      final response = await _dio.get(
        '/api/v1/data/market/${_encodeSymbol(symbol)}',
        queryParameters: {
          'timeframe': timeframe,
          'limit': limit,
        },
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
      final data = response.data;
      if (data is List) return data;
      return [];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> refreshMarketData({
    String symbol = 'HBAR/USDT',
    String timeframe = '1h',
  }) async {
    try {
      final response = await _dio.post(
        '/api/v1/data/refresh',
        queryParameters: {
          'symbol': symbol,
          'timeframe': timeframe,
          'limit': 100,
        },
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        final fallback = await _dio.post(
          '/api/v1/data/collect/market',
          queryParameters: {
            'symbol': symbol,
            'timeframe': timeframe,
            'limit': 100,
          },
        );
        return Map<String, dynamic>.from(fallback.data as Map);
      }
      throw _handleError(e);
    }
  }

  // ===== Predictions / explain / risk =====
  Future<Map<String, dynamic>> getLatestPrediction({
    String symbol = 'HBAR/USDT',
    String timeframe = '1h',
  }) async {
    try {
      final response = await _dio.get(
        '/api/v1/ml/predictions/${_encodeSymbol(symbol)}/latest',
        queryParameters: {'timeframe': timeframe},
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getLatestExplanation({
    required String symbol,
    String timeframe = '1h',
  }) async {
    try {
      final response = await _dio.get(
        '/api/v1/explain/latest/${_encodeSymbol(symbol)}',
        queryParameters: {'timeframe': timeframe},
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getRiskAssessment({
    required String symbol,
    String timeframe = '1h',
  }) async {
    try {
      final response = await _dio.get(
        '/api/v1/risk/assessment/${_encodeSymbol(symbol)}',
        queryParameters: {'timeframe': timeframe},
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<List<dynamic>> getAlerts({int limit = 20}) async {
    try {
      final response = await _dio.get(
        '/api/v1/risk/alerts',
        queryParameters: {'limit': limit},
      );
      final data = response.data;
      if (data is List) return data;
      if (data is Map && data['items'] is List) return data['items'] as List;
      return [];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> acknowledgeAlert(String alertId) async {
    try {
      final response =
          await _dio.patch('/api/v1/risk/alerts/$alertId/acknowledge');
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ===== Chat =====
  Future<Map<String, dynamic>> sendMessage({
    required String message,
    List<Map<String, String>>? history,
    String userId = 'default',
    String? sessionId,
  }) async {
    try {
      final payload = <String, dynamic>{
        'message': message,
      };
      if (history != null) {
        payload['history'] = history;
      }
      if (_shouldSendUserId(userId)) {
        payload['user_id'] = userId;
      }
      if (sessionId != null && sessionId.trim().isNotEmpty) {
        payload['session_id'] = sessionId;
      }

      final response = await _dio.post(
        '/api/v1/chat/message',
        data: payload,
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> listChatSessions(
      {String userId = 'default'}) async {
    try {
      final params = <String, dynamic>{};
      if (_shouldSendUserId(userId)) {
        params['user_id'] = userId;
      }
      final response =
          await _dio.get('/api/v1/chat/sessions', queryParameters: params);
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> createChatSession({
    String userId = 'default',
    String? title,
  }) async {
    try {
      final payload = <String, dynamic>{};
      if (title != null && title.trim().isNotEmpty) {
        payload['title'] = title;
      }
      if (_shouldSendUserId(userId)) {
        payload['user_id'] = userId;
      }
      final response = await _dio.post('/api/v1/chat/sessions', data: payload);
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getChatSession({
    required String sessionId,
    String userId = 'default',
  }) async {
    try {
      final params = <String, dynamic>{};
      if (_shouldSendUserId(userId)) {
        params['user_id'] = userId;
      }
      final response = await _dio.get(
        '/api/v1/chat/sessions/$sessionId',
        queryParameters: params,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ===== Sandbox portfolio =====
  Future<Map<String, dynamic>> getSandboxAccount(
      {String userId = 'default'}) async {
    try {
      final params = <String, dynamic>{};
      if (_shouldSendUserId(userId)) {
        params['user_id'] = userId;
      }
      final response =
          await _dio.get('/api/v1/sandbox/account', queryParameters: params);
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        final params = <String, dynamic>{};
        if (_shouldSendUserId(userId)) {
          params['user_id'] = userId;
        }
        final fallback = await _dio.get('/api/v1/sandbox/portfolio',
            queryParameters: params);
        return Map<String, dynamic>.from(fallback.data as Map);
      }
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> placeSandboxOrder({
    required String side,
    required double quantity,
    String symbol = 'HBAR/USDT',
    double? currentPrice,
    String userId = 'default',
  }) async {
    try {
      final params = <String, dynamic>{};
      if (_shouldSendUserId(userId)) {
        params['user_id'] = userId;
      }
      final response = await _dio.post(
        '/api/v1/sandbox/order',
        data: {
          'symbol': symbol,
          'side': side,
          'quantity': quantity,
          'current_price': currentPrice,
        },
        queryParameters: params,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getSandboxPortfolio(
      {String userId = 'default'}) async {
    try {
      final params = <String, dynamic>{};
      if (_shouldSendUserId(userId)) {
        params['user_id'] = userId;
      }
      final response =
          await _dio.get('/api/v1/sandbox/portfolio', queryParameters: params);
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> resetSandbox({String userId = 'default'}) async {
    try {
      final payload = <String, dynamic>{};
      if (_shouldSendUserId(userId)) {
        payload['user_id'] = userId;
      }
      final response = await _dio.post('/api/v1/sandbox/account/reset',
          queryParameters: payload);
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        final payload = <String, dynamic>{};
        if (_shouldSendUserId(userId)) {
          payload['user_id'] = userId;
        }
        final fallback =
            await _dio.post('/api/v1/sandbox/reset', data: payload);
        return Map<String, dynamic>.from(fallback.data as Map);
      }
      throw _handleError(e);
    }
  }

  // ===== Strategies =====
  Future<List<dynamic>> listStrategies({String userId = 'default'}) async {
    try {
      final params = <String, dynamic>{};
      if (_shouldSendUserId(userId)) {
        params['user_id'] = userId;
      }
      final response =
          await _dio.get('/api/v1/strategies', queryParameters: params);
      final data = response.data;
      if (data is List) return data;
      if (data is Map && data['items'] is List) return data['items'] as List;
      return [];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> evaluateStrategy(
    String strategyId, {
    String userId = 'default',
  }) async {
    try {
      final params = <String, dynamic>{};
      if (_shouldSendUserId(userId)) {
        params['user_id'] = userId;
      }
      final response = await _dio.post(
        '/api/v1/strategies/$strategyId/evaluate',
        queryParameters: params,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> enableStrategy(
    String strategyId, {
    String userId = 'default',
  }) async {
    try {
      final params = <String, dynamic>{};
      if (_shouldSendUserId(userId)) {
        params['user_id'] = userId;
      }
      final response = await _dio.post(
        '/api/v1/strategies/$strategyId/enable',
        queryParameters: params,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> disableStrategy(
    String strategyId, {
    String userId = 'default',
  }) async {
    try {
      final params = <String, dynamic>{};
      if (_shouldSendUserId(userId)) {
        params['user_id'] = userId;
      }
      final response = await _dio.post(
        '/api/v1/strategies/$strategyId/disable',
        queryParameters: params,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<List<dynamic>> getStrategySignals(
    String strategyId, {
    int limit = 50,
    String userId = 'default',
  }) async {
    try {
      final params = <String, dynamic>{'limit': limit};
      if (_shouldSendUserId(userId)) {
        params['user_id'] = userId;
      }
      final response = await _dio.get(
        '/api/v1/strategies/$strategyId/signals',
        queryParameters: params,
      );
      final data = response.data;
      if (data is List) return data;
      if (data is Map && data['items'] is List) return data['items'] as List;
      return [];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> confirmSignal(
    String signalId, {
    bool confirm = true,
    String userId = 'default',
  }) async {
    try {
      final params = <String, dynamic>{'confirm': confirm};
      if (_shouldSendUserId(userId)) {
        params['user_id'] = userId;
      }
      final response = await _dio.post(
        '/api/v1/strategies/signals/$signalId/confirm',
        queryParameters: params,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ===== Backtesting =====
  Future<Map<String, dynamic>> runBacktest({
    required String strategyName,
    required String symbol,
    required String timeframe,
    required bool walkForward,
    required Map<String, dynamic> parameters,
  }) async {
    try {
      final response = await _dio.post(
        '/api/v1/backtest/run',
        data: {
          'strategy_name': strategyName,
          'symbol': symbol,
          'timeframe': timeframe,
          'walk_forward': walkForward,
          'parameters': parameters,
        },
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<List<dynamic>> getBacktestResults({int limit = 20}) async {
    try {
      final response = await _dio.get(
        '/api/v1/backtest/results',
        queryParameters: {'limit': limit},
      );
      final data = response.data;
      if (data is List) return data;
      if (data is Map && data['items'] is List) return data['items'] as List;
      return [];
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getBacktestReliability({
    required String symbol,
    required String timeframe,
    required Map<String, dynamic> parameters,
  }) async {
    try {
      final response = await _dio.post(
        '/api/v1/backtest/reliability',
        data: {
          'symbol': symbol,
          'timeframe': timeframe,
          'parameters': parameters,
        },
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> runBacktestCostStress({
    required String symbol,
    required String timeframe,
    required Map<String, dynamic> parameters,
    List<double> feeMultipliers = const [1.0, 2.0, 3.0],
  }) async {
    try {
      final response = await _dio.post(
        '/api/v1/backtest/cost-stress',
        data: {
          'symbol': symbol,
          'timeframe': timeframe,
          'fee_multipliers': feeMultipliers,
          'parameters': parameters,
        },
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> deleteBacktest(String backtestId) async {
    try {
      final response =
          await _dio.delete('/api/v1/backtest/results/$backtestId');
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> deleteBacktestHistory() async {
    try {
      final response = await _dio.delete('/api/v1/backtest/results');
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }
}

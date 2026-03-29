import 'dart:math';
import 'package:logger/logger.dart';
import '../../../services/trading_api_service.dart';
import '../models/trading_models.dart';

class TradingRepository {
  final TradingApiService _tradingApiService;
  final Logger _logger = Logger();

  static const List<String> multiTimeframes = ['5m', '15m', '1h', '4h', '1d'];
  static const List<String> referencePairs = [
    'BTC/USDT',
    'ETH/USDT',
    'SOL/USDT',
    'XRP/USDT'
  ];

  TradingRepository({TradingApiService? tradingApiService})
      : _tradingApiService = tradingApiService ?? TradingApiService();

  Future<T?> _safe<T>(String context, Future<T> Function() fn) async {
    try {
      return await fn();
    } catch (e) {
      _logger.w('[$context] $e');
      return null;
    }
  }

  List<TradingCandle> _parseCandles(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => TradingCandle.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  // ===== Overview =====
  Future<TradingOverviewBundle> getOverview(
      String symbol, String timeframe) async {
    final healthFuture =
        _safe('healthCheck', () => _tradingApiService.healthCheck());
    final predictionFuture = _safe(
      'getLatestPrediction',
      () => _tradingApiService.getLatestPrediction(
          symbol: symbol, timeframe: timeframe),
    );
    final riskFuture = _safe(
      'getRiskAssessment',
      () => _tradingApiService.getRiskAssessment(
          symbol: symbol, timeframe: timeframe),
    );
    final explanationFuture = _safe(
      'getLatestExplanation',
      () => _tradingApiService.getLatestExplanation(
          symbol: symbol, timeframe: timeframe),
    );
    final candlesFuture = _safe(
      'getCandles',
      () => _tradingApiService.getCandles(
          symbol: symbol, timeframe: timeframe, limit: 200),
    );
    final alertsFuture =
        _safe('getAlerts', () => _tradingApiService.getAlerts(limit: 20));

    await Future.wait([
      healthFuture,
      predictionFuture,
      riskFuture,
      explanationFuture,
      candlesFuture,
      alertsFuture,
    ]);

    final health = await healthFuture;
    final predictionRaw = await predictionFuture;
    final riskRaw = await riskFuture;
    final explanationRaw = await explanationFuture;
    final candlesRaw = await candlesFuture;
    final alertsRaw = await alertsFuture;

    final prediction = predictionRaw == null
        ? null
        : TradingPrediction.fromJson(predictionRaw);
    final risk =
        riskRaw == null ? null : TradingRiskAssessment.fromJson(riskRaw);
    final explanation = explanationRaw == null
        ? null
        : TradingExplanation.fromJson(explanationRaw);
    final candles = _parseCandles(candlesRaw);
    final alerts = (alertsRaw ?? [])
        .whereType<Map>()
        .map((e) => TradingAlert.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return TradingOverviewBundle(
      prediction: prediction,
      risk: risk,
      explanation: explanation,
      candles: candles,
      alerts: alerts,
      backendOnline: health != null,
      fetchedAt: DateTime.now(),
    );
  }

  Future<void> acknowledgeAlert(String alertId) async {
    await _tradingApiService.acknowledgeAlert(alertId);
  }

  // ===== Multi-timeframe =====
  Future<List<TimeframeSignal>> getMultiTimeframeSignals(String symbol) async {
    final futures = multiTimeframes.map((tf) async {
      final prediction = await _safe(
        'getLatestPrediction($tf)',
        () => _tradingApiService.getLatestPrediction(
            symbol: symbol, timeframe: tf),
      );

      if (prediction == null) {
        return TimeframeSignal(
          timeframe: tf,
          direction: 'neutral',
          confidence: 0,
          hasError: true,
        );
      }

      return TimeframeSignal(
        timeframe: tf,
        direction: (prediction['prediction'] ?? 'neutral').toString(),
        confidence: ((_toDouble(prediction['confidence'])) * 100).round(),
        hasError: false,
      );
    }).toList();

    return Future.wait(futures);
  }

  // ===== Correlation =====
  Future<List<CorrelationItem>> getCorrelations(String symbol) async {
    final pairs = referencePairs.where((p) => p != symbol).toList();
    final baseRaw = await _safe(
      'getCandles(base)',
      () => _tradingApiService.getCandles(
          symbol: symbol, timeframe: '1h', limit: 50),
    );

    final baseCandles = _parseCandles(baseRaw);
    final baseReturns = _buildReturns(baseCandles);

    if (baseReturns.length < 2) {
      return pairs
          .map((pair) => CorrelationItem(symbol: pair, correlation: 0))
          .toList();
    }

    final futures = pairs.map((pair) async {
      final pairRaw = await _safe(
        'getCandles($pair)',
        () => _tradingApiService.getCandles(
            symbol: pair, timeframe: '1h', limit: 50),
      );
      final pairCandles = _parseCandles(pairRaw);
      final pairReturns = _buildReturns(pairCandles);
      final correlation = _pearsonCorrelation(baseReturns, pairReturns);
      return CorrelationItem(symbol: pair, correlation: correlation);
    }).toList();

    return Future.wait(futures);
  }

  List<double> _buildReturns(List<TradingCandle> candles) {
    if (candles.length < 2) return [];
    final returns = <double>[];
    for (var i = 1; i < candles.length; i++) {
      final previous = candles[i - 1].close;
      final current = candles[i].close;
      if (previous == 0) continue;
      returns.add((current - previous) / previous);
    }
    return returns;
  }

  double _pearsonCorrelation(List<double> x, List<double> y) {
    final n = min(x.length, y.length);
    if (n < 2) return 0;
    final xSlice = x.take(n).toList();
    final ySlice = y.take(n).toList();
    final meanX = xSlice.reduce((a, b) => a + b) / n;
    final meanY = ySlice.reduce((a, b) => a + b) / n;

    var num = 0.0;
    var denX = 0.0;
    var denY = 0.0;
    for (var i = 0; i < n; i++) {
      final dx = xSlice[i] - meanX;
      final dy = ySlice[i] - meanY;
      num += dx * dy;
      denX += dx * dx;
      denY += dy * dy;
    }

    if (denX == 0 || denY == 0) return 0;
    return num / sqrt(denX * denY);
  }

  // ===== Chat =====
  Future<List<TradingSession>> listChatSessions(
      {String userId = 'default'}) async {
    final response = await _tradingApiService.listChatSessions(userId: userId);
    final rawItems = response['items'];
    if (rawItems is! List) return [];
    return rawItems
        .whereType<Map>()
        .map((e) => TradingSession.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<TradingChatSessionDetail> getChatSession(
    String sessionId, {
    String userId = 'default',
  }) async {
    final response = await _tradingApiService.getChatSession(
      sessionId: sessionId,
      userId: userId,
    );
    return TradingChatSessionDetail.fromJson(response);
  }

  Future<TradingSession?> createChatSession({
    String userId = 'default',
    String? title,
  }) async {
    final response = await _tradingApiService.createChatSession(
      userId: userId,
      title: title,
    );
    final sessionId = response['session_id']?.toString() ?? '';
    if (sessionId.isEmpty) return null;
    return TradingSession(
      sessionId: sessionId,
      title: (response['title'] ?? 'New chat').toString(),
      updatedAt: DateTime.now(),
      preview: '',
      messageCount: 0,
      pinned: false,
    );
  }

  Future<TradingMessageResponse> sendMessage({
    required String message,
    required List<Map<String, String>> history,
    String userId = 'default',
    String? sessionId,
  }) async {
    final response = await _tradingApiService.sendMessage(
      message: message,
      history: history,
      userId: userId,
      sessionId: sessionId,
    );
    return TradingMessageResponse.fromJson(response);
  }

  Future<TradingPortfolio?> getSandboxPortfolio(
      {String userId = 'default'}) async {
    final response = await _safe(
      'getSandboxPortfolio',
      () => _tradingApiService.getSandboxAccount(userId: userId),
    );
    if (response == null) return null;
    return TradingPortfolio.fromJson(response);
  }

  Future<Map<String, dynamic>> placeSandboxOrder({
    required String side,
    required double quantity,
    String symbol = 'HBAR/USDT',
    double? currentPrice,
    String userId = 'default',
  }) async {
    return _tradingApiService.placeSandboxOrder(
      side: side,
      quantity: quantity,
      symbol: symbol,
      currentPrice: currentPrice,
      userId: userId,
    );
  }

  Future<void> resetSandbox({String userId = 'default'}) async {
    await _tradingApiService.resetSandbox(userId: userId);
  }

  Future<List<TradingStrategy>> listStrategies(
      {String userId = 'default'}) async {
    final response = await _tradingApiService.listStrategies(userId: userId);
    return response
        .whereType<Map>()
        .map((e) => TradingStrategy.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> evaluateStrategy(String strategyId,
      {String userId = 'default'}) async {
    await _tradingApiService.evaluateStrategy(strategyId, userId: userId);
  }

  Future<void> enableStrategy(String strategyId,
      {String userId = 'default'}) async {
    await _tradingApiService.enableStrategy(strategyId, userId: userId);
  }

  Future<void> disableStrategy(String strategyId,
      {String userId = 'default'}) async {
    await _tradingApiService.disableStrategy(strategyId, userId: userId);
  }

  Future<List<TradingStrategySignal>> getStrategySignals(String strategyId,
      {int limit = 50, String userId = 'default'}) async {
    final response = await _tradingApiService.getStrategySignals(
      strategyId,
      limit: limit,
      userId: userId,
    );

    return response
        .whereType<Map>()
        .map(
            (e) => TradingStrategySignal.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> confirmSignal(
    String signalId, {
    bool confirm = true,
    String userId = 'default',
  }) async {
    await _tradingApiService.confirmSignal(
      signalId,
      confirm: confirm,
      userId: userId,
    );
  }

  // ===== Backtest =====
  Future<TradingBacktestResult> runBacktest({
    required String strategyName,
    required String symbol,
    required String timeframe,
    required bool walkForward,
    required Map<String, dynamic> parameters,
  }) async {
    final response = await _tradingApiService.runBacktest(
      strategyName: strategyName,
      symbol: symbol,
      timeframe: timeframe,
      walkForward: walkForward,
      parameters: parameters,
    );
    return TradingBacktestResult.fromJson(response);
  }

  Future<TradingBacktestReliability> getBacktestReliability({
    required String symbol,
    required String timeframe,
    required Map<String, dynamic> parameters,
  }) async {
    final response = await _tradingApiService.getBacktestReliability(
      symbol: symbol,
      timeframe: timeframe,
      parameters: parameters,
    );
    return TradingBacktestReliability.fromJson(response);
  }

  Future<TradingBacktestCostStress> runBacktestCostStress({
    required String symbol,
    required String timeframe,
    required Map<String, dynamic> parameters,
    List<double> feeMultipliers = const [1.0, 2.0, 3.0],
  }) async {
    final response = await _tradingApiService.runBacktestCostStress(
      symbol: symbol,
      timeframe: timeframe,
      parameters: parameters,
      feeMultipliers: feeMultipliers,
    );
    return TradingBacktestCostStress.fromJson(response);
  }

  Future<List<TradingBacktestResult>> getBacktestResults(
      {int limit = 20}) async {
    final response = await _tradingApiService.getBacktestResults(limit: limit);
    return response
        .whereType<Map>()
        .map(
            (e) => TradingBacktestResult.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> deleteBacktest(String backtestId) async {
    await _tradingApiService.deleteBacktest(backtestId);
  }

  Future<void> deleteBacktestHistory() async {
    await _tradingApiService.deleteBacktestHistory();
  }

  Future<void> refreshMarketData({
    required String symbol,
    required String timeframe,
  }) async {
    await _tradingApiService.refreshMarketData(
        symbol: symbol, timeframe: timeframe);
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}

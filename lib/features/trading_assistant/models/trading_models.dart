double _asDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int _asInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

DateTime _asDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value is int) {
    if (value > 9999999999) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.fromMillisecondsSinceEpoch(value * 1000);
  }
  if (value is String) {
    return DateTime.tryParse(value) ?? DateTime.now();
  }
  return DateTime.now();
}

class TradingCandle {
  final DateTime timestamp;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;

  TradingCandle({
    required this.timestamp,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  factory TradingCandle.fromJson(Map<String, dynamic> json) {
    final rawTimestamp = json['timestamp'] ?? json['time'] ?? json['datetime'];
    return TradingCandle(
      timestamp: _asDateTime(rawTimestamp),
      open: _asDouble(json['open']),
      high: _asDouble(json['high']),
      low: _asDouble(json['low']),
      close: _asDouble(json['close']),
      volume: _asDouble(json['volume']),
    );
  }
}

class TradingPrediction {
  final String prediction;
  final double confidence;
  final String modelType;
  final Map<String, dynamic> indicators;
  final List<String> reasons;

  TradingPrediction({
    required this.prediction,
    required this.confidence,
    required this.modelType,
    required this.indicators,
    required this.reasons,
  });

  factory TradingPrediction.fromJson(Map<String, dynamic> json) {
    final indicatorsRaw = json['indicators'];
    return TradingPrediction(
      prediction: (json['prediction'] ?? 'neutral').toString(),
      confidence: _asDouble(json['confidence']),
      modelType: (json['model_type'] ?? '').toString(),
      indicators: indicatorsRaw is Map<String, dynamic>
          ? indicatorsRaw
          : indicatorsRaw is Map
              ? Map<String, dynamic>.from(indicatorsRaw)
              : <String, dynamic>{},
      reasons: (json['reasons'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class TradingRiskAssessment {
  final double riskScore;
  final String riskLevel;
  final Map<String, dynamic> positionSizing;
  final Map<String, dynamic> stopLoss;
  final Map<String, dynamic> allocation;
  final Map<String, dynamic> drawdown;

  TradingRiskAssessment({
    required this.riskScore,
    required this.riskLevel,
    required this.positionSizing,
    required this.stopLoss,
    required this.allocation,
    required this.drawdown,
  });

  factory TradingRiskAssessment.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> readMap(dynamic value) {
      if (value is Map<String, dynamic>) return value;
      if (value is Map) return Map<String, dynamic>.from(value);
      return <String, dynamic>{};
    }

    return TradingRiskAssessment(
      riskScore: _asDouble(json['risk_score']),
      riskLevel: (json['risk_level'] ?? 'unknown').toString(),
      positionSizing: readMap(json['position_sizing']),
      stopLoss: readMap(json['stop_loss']),
      allocation: readMap(json['allocation']),
      drawdown: readMap(json['drawdown']),
    );
  }
}

class TradingFeatureImportance {
  final String featureName;
  final double importance;
  final String direction;
  final String interpretation;

  TradingFeatureImportance({
    required this.featureName,
    required this.importance,
    required this.direction,
    required this.interpretation,
  });

  factory TradingFeatureImportance.fromJson(Map<String, dynamic> json) {
    return TradingFeatureImportance(
      featureName: (json['feature_name'] ?? '').toString(),
      importance: _asDouble(json['importance']),
      direction: (json['direction'] ?? '').toString(),
      interpretation: (json['interpretation'] ?? '').toString(),
    );
  }
}

class TradingExplanation {
  final List<TradingFeatureImportance> featureImportances;
  final String narrative;

  TradingExplanation({
    required this.featureImportances,
    required this.narrative,
  });

  factory TradingExplanation.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['feature_importances'] as List<dynamic>? ?? [];
    return TradingExplanation(
      featureImportances: rawFeatures
          .whereType<Map>()
          .map((e) =>
              TradingFeatureImportance.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      narrative: (json['narrative'] ?? '').toString(),
    );
  }
}

class TradingAlert {
  final String alertId;
  final String type;
  final String severity;
  final String symbol;
  final String message;
  final bool acknowledged;
  final DateTime createdAt;

  TradingAlert({
    required this.alertId,
    required this.type,
    required this.severity,
    required this.symbol,
    required this.message,
    required this.acknowledged,
    required this.createdAt,
  });

  factory TradingAlert.fromJson(Map<String, dynamic> json) {
    return TradingAlert(
      alertId: (json['alert_id'] ?? json['id'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      severity: (json['severity'] ?? 'info').toString(),
      symbol: (json['symbol'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      acknowledged: json['acknowledged'] == true,
      createdAt: _asDateTime(json['created_at']),
    );
  }
}

class TradingOverviewBundle {
  final TradingPrediction? prediction;
  final TradingRiskAssessment? risk;
  final TradingExplanation? explanation;
  final List<TradingCandle> candles;
  final List<TradingAlert> alerts;
  final bool backendOnline;
  final DateTime fetchedAt;

  TradingOverviewBundle({
    required this.prediction,
    required this.risk,
    required this.explanation,
    required this.candles,
    required this.alerts,
    required this.backendOnline,
    required this.fetchedAt,
  });
}

enum TradingMessageRole { user, assistant }

class TradingMessage {
  final String id;
  final TradingMessageRole role;
  final String content;
  final DateTime timestamp;
  final String? engine;
  final double? confidence;
  final List<String> sources;
  final String? tool;
  final dynamic toolOutput;
  final String? thought;

  TradingMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.engine,
    this.confidence,
    this.sources = const [],
    this.tool,
    this.toolOutput,
    this.thought,
  });

  factory TradingMessage.fromJson(Map<String, dynamic> json,
      {int indexHint = 0}) {
    final roleValue = (json['role'] ?? '').toString().toLowerCase();
    final role = roleValue == 'assistant'
        ? TradingMessageRole.assistant
        : TradingMessageRole.user;
    return TradingMessage(
      id: (json['id'] ?? '${role.name}-$indexHint').toString(),
      role: role,
      content: (json['content'] ?? '').toString(),
      timestamp: _asDateTime(json['timestamp']),
      engine: json['engine']?.toString(),
      confidence:
          json['confidence'] == null ? null : _asDouble(json['confidence']),
      sources: (json['sources'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      tool: json['tool']?.toString(),
      toolOutput: json['tool_output'] ?? json['toolOutput'],
      thought: json['thought']?.toString(),
    );
  }

  Map<String, String> toHistoryMap() {
    return {
      'role': role == TradingMessageRole.assistant ? 'assistant' : 'user',
      'content': content,
    };
  }
}

class TradingSession {
  final String sessionId;
  final String title;
  final DateTime? updatedAt;
  final String preview;
  final int messageCount;
  final bool pinned;

  TradingSession({
    required this.sessionId,
    required this.title,
    required this.updatedAt,
    required this.preview,
    required this.messageCount,
    required this.pinned,
  });

  factory TradingSession.fromJson(Map<String, dynamic> json) {
    final rawUpdatedAt = json['updated_at'];
    return TradingSession(
      sessionId: (json['session_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled chat').toString(),
      updatedAt: rawUpdatedAt == null ? null : _asDateTime(rawUpdatedAt),
      preview: (json['preview'] ?? '').toString(),
      messageCount: _asInt(json['message_count']),
      pinned: json['pinned'] == true,
    );
  }
}

class TradingChatSessionDetail {
  final String sessionId;
  final String title;
  final List<TradingMessage> messages;

  TradingChatSessionDetail({
    required this.sessionId,
    required this.title,
    required this.messages,
  });

  factory TradingChatSessionDetail.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'] as List<dynamic>? ?? [];
    final messages = rawMessages
        .whereType<Map>()
        .toList()
        .asMap()
        .entries
        .map(
          (entry) => TradingMessage.fromJson(
            Map<String, dynamic>.from(entry.value),
            indexHint: entry.key,
          ),
        )
        .toList();

    return TradingChatSessionDetail(
      sessionId: (json['session_id'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled chat').toString(),
      messages: messages,
    );
  }
}

class TradingMessageResponse {
  final String response;
  final String? sessionId;
  final String? tool;
  final dynamic toolOutput;
  final String? engine;
  final double? confidence;
  final List<String> sources;
  final String? thought;

  TradingMessageResponse({
    required this.response,
    required this.sessionId,
    required this.tool,
    required this.toolOutput,
    required this.engine,
    required this.confidence,
    required this.sources,
    required this.thought,
  });

  factory TradingMessageResponse.fromJson(Map<String, dynamic> json) {
    return TradingMessageResponse(
      response: (json['response'] ?? '').toString(),
      sessionId: json['session_id']?.toString(),
      tool: json['tool']?.toString(),
      toolOutput: json['tool_output'],
      engine: json['engine']?.toString(),
      confidence:
          json['confidence'] == null ? null : _asDouble(json['confidence']),
      sources: (json['sources'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      thought: json['thought']?.toString(),
    );
  }
}

class TradingPortfolioPosition {
  final String symbol;
  final double amount;
  final double avgEntryPrice;
  final double currentPrice;
  final double currentValue;
  final double pnl;
  final double pnlPct;

  TradingPortfolioPosition({
    required this.symbol,
    required this.amount,
    required this.avgEntryPrice,
    required this.currentPrice,
    required this.currentValue,
    required this.pnl,
    required this.pnlPct,
  });
}

class TradingTrade {
  final String action;
  final String symbol;
  final double amount;
  final double price;
  final DateTime timestamp;

  TradingTrade({
    required this.action,
    required this.symbol,
    required this.amount,
    required this.price,
    required this.timestamp,
  });

  factory TradingTrade.fromJson(Map<String, dynamic> json) {
    return TradingTrade(
      action: (json['action'] ?? '').toString(),
      symbol: (json['symbol'] ?? '').toString(),
      amount: _asDouble(json['amount']),
      price: _asDouble(json['price']),
      timestamp: _asDateTime(json['timestamp']),
    );
  }
}

class TradingPortfolio {
  final double usdtBalance;
  final double balance;
  final double totalValue;
  final double initialBalance;
  final double totalPnl;
  final double totalPnlPct;
  final int totalTrades;
  final int winningTrades;
  final List<TradingPortfolioPosition> positions;
  final List<TradingTrade> trades;

  TradingPortfolio({
    required this.usdtBalance,
    required this.balance,
    required this.totalValue,
    required this.initialBalance,
    required this.totalPnl,
    required this.totalPnlPct,
    required this.totalTrades,
    required this.winningTrades,
    required this.positions,
    required this.trades,
  });

  factory TradingPortfolio.fromJson(Map<String, dynamic> json) {
    final tradesRaw = (json['trades'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((e) => TradingTrade.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final positionsRaw = json['positions'];
    final List<TradingPortfolioPosition> positions = [];
    if (positionsRaw is List) {
      for (final item in positionsRaw.whereType<Map>()) {
        final data = Map<String, dynamic>.from(item);
        final symbol = (data['symbol'] ?? '').toString();
        final amount = _asDouble(data['quantity'] ?? data['amount']);
        final currentPrice = _asDouble(data['current_price']);
        final currentValue = _asDouble(data['current_value']);
        positions.add(
          TradingPortfolioPosition(
            symbol: symbol,
            amount: amount,
            avgEntryPrice: _asDouble(data['avg_entry_price']),
            currentPrice: currentPrice,
            currentValue: currentValue,
            pnl: _asDouble(data['unrealized_pnl'] ?? data['pnl']),
            pnlPct: _asDouble(data['unrealized_pnl_pct'] ?? data['pnl_pct']),
          ),
        );
      }
    } else if (positionsRaw is Map) {
      for (final entry in positionsRaw.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (value is! Map) continue;
        final data = Map<String, dynamic>.from(value);
        final amount = _asDouble(data['amount'] ?? data['quantity']);
        positions.add(
          TradingPortfolioPosition(
            symbol: key,
            amount: amount,
            avgEntryPrice: _asDouble(data['avg_entry_price']),
            currentPrice: _asDouble(data['current_price']),
            currentValue: _asDouble(data['current_value']),
            pnl: _asDouble(data['pnl'] ?? data['unrealized_pnl']),
            pnlPct: _asDouble(data['pnl_pct'] ?? data['unrealized_pnl_pct']),
          ),
        );
      }
    }

    final balance = _asDouble(json['balance'] ?? json['usdt_balance']);
    final initialBalance = _asDouble(json['initial_balance'], 10000);
    final totalValue = _asDouble(json['total_value'], balance);
    final totalPnl = _asDouble(json['total_pnl'], totalValue - initialBalance);
    final totalPnlPct = _asDouble(
      json['total_pnl_pct'],
      initialBalance > 0 ? (totalPnl / initialBalance) * 100 : 0,
    );

    return TradingPortfolio(
      usdtBalance: _asDouble(json['usdt_balance'], balance),
      balance: balance,
      totalValue: totalValue,
      initialBalance: initialBalance,
      totalPnl: totalPnl,
      totalPnlPct: totalPnlPct,
      totalTrades: _asInt(json['total_trades'], tradesRaw.length),
      winningTrades: _asInt(json['winning_trades']),
      positions: positions,
      trades: tradesRaw,
    );
  }
}

class TradingBacktestMetrics {
  final int totalTrades;
  final double winRate;
  final double profitFactor;
  final double sharpeRatio;
  final double totalReturnPct;
  final double maxDrawdownPct;
  final double expectancy;
  final double finalEquity;

  TradingBacktestMetrics({
    required this.totalTrades,
    required this.winRate,
    required this.profitFactor,
    required this.sharpeRatio,
    required this.totalReturnPct,
    required this.maxDrawdownPct,
    required this.expectancy,
    required this.finalEquity,
  });

  factory TradingBacktestMetrics.fromJson(Map<String, dynamic> json) {
    return TradingBacktestMetrics(
      totalTrades: _asInt(json['total_trades']),
      winRate: _asDouble(json['win_rate']),
      profitFactor: _asDouble(json['profit_factor']),
      sharpeRatio: _asDouble(json['sharpe_ratio']),
      totalReturnPct: _asDouble(json['total_return_pct']),
      maxDrawdownPct: _asDouble(json['max_drawdown_pct']),
      expectancy: _asDouble(json['expectancy']),
      finalEquity: _asDouble(json['final_equity']),
    );
  }
}

class TradingBacktestEquityPoint {
  final DateTime timestamp;
  final double equity;

  TradingBacktestEquityPoint({
    required this.timestamp,
    required this.equity,
  });

  factory TradingBacktestEquityPoint.fromJson(Map<String, dynamic> json) {
    return TradingBacktestEquityPoint(
      timestamp: _asDateTime(json['timestamp']),
      equity: _asDouble(json['equity']),
    );
  }
}

class TradingBacktestTrade {
  final DateTime? entryTime;
  final DateTime? exitTime;
  final String direction;
  final double entryPrice;
  final double exitPrice;
  final double pnlPct;
  final String exitReason;
  final int barsHeld;

  TradingBacktestTrade({
    required this.entryTime,
    required this.exitTime,
    required this.direction,
    required this.entryPrice,
    required this.exitPrice,
    required this.pnlPct,
    required this.exitReason,
    required this.barsHeld,
  });

  factory TradingBacktestTrade.fromJson(Map<String, dynamic> json) {
    return TradingBacktestTrade(
      entryTime:
          json['entry_time'] == null ? null : _asDateTime(json['entry_time']),
      exitTime:
          json['exit_time'] == null ? null : _asDateTime(json['exit_time']),
      direction: (json['direction'] ?? '').toString(),
      entryPrice: _asDouble(json['entry_price']),
      exitPrice: _asDouble(json['exit_price']),
      pnlPct: _asDouble(json['pnl_pct']),
      exitReason: (json['exit_reason'] ?? '').toString(),
      barsHeld: _asInt(json['bars_held']),
    );
  }
}

class TradingBacktestResult {
  final String? id;
  final String? backtestId;
  final String strategyName;
  final String symbol;
  final String timeframe;
  final String status;
  final TradingBacktestMetrics? results;
  final List<TradingBacktestEquityPoint> equityCurve;
  final List<TradingBacktestTrade> trades;
  final DateTime? createdAt;

  TradingBacktestResult({
    required this.id,
    required this.backtestId,
    required this.strategyName,
    required this.symbol,
    required this.timeframe,
    required this.status,
    required this.results,
    required this.equityCurve,
    required this.trades,
    required this.createdAt,
  });

  factory TradingBacktestResult.fromJson(Map<String, dynamic> json) {
    final rawResults = json['results'];
    final rawEquityCurve = json['equity_curve'] as List<dynamic>? ?? [];
    final rawTrades = json['trades'] as List<dynamic>? ?? [];

    return TradingBacktestResult(
      id: json['id']?.toString(),
      backtestId: json['backtest_id']?.toString(),
      strategyName: (json['strategy_name'] ?? '').toString(),
      symbol: (json['symbol'] ?? '').toString(),
      timeframe: (json['timeframe'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      results: rawResults is Map
          ? TradingBacktestMetrics.fromJson(
              Map<String, dynamic>.from(rawResults))
          : null,
      equityCurve: rawEquityCurve
          .whereType<Map>()
          .map((e) =>
              TradingBacktestEquityPoint.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      trades: rawTrades
          .whereType<Map>()
          .map((e) =>
              TradingBacktestTrade.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      createdAt:
          json['created_at'] == null ? null : _asDateTime(json['created_at']),
    );
  }

  String get resolvedId => backtestId ?? id ?? '';
}

class TradingBacktestReliability {
  final double score;
  final String grade;
  final String interpretation;

  TradingBacktestReliability({
    required this.score,
    required this.grade,
    required this.interpretation,
  });

  factory TradingBacktestReliability.fromJson(Map<String, dynamic> json) {
    final reliabilityRaw = json['reliability'];
    final reliability = reliabilityRaw is Map
        ? Map<String, dynamic>.from(reliabilityRaw)
        : <String, dynamic>{};

    return TradingBacktestReliability(
      score: _asDouble(reliability['score']),
      grade: (reliability['grade'] ?? 'C').toString(),
      interpretation: (reliability['interpretation'] ?? '').toString(),
    );
  }
}

class TradingBacktestCostStressRun {
  final double feeMultiplier;
  final double feeBps;
  final double slippageBps;
  final double totalReturnPct;
  final double sharpeRatio;
  final double maxDrawdownPct;

  TradingBacktestCostStressRun({
    required this.feeMultiplier,
    required this.feeBps,
    required this.slippageBps,
    required this.totalReturnPct,
    required this.sharpeRatio,
    required this.maxDrawdownPct,
  });

  factory TradingBacktestCostStressRun.fromJson(Map<String, dynamic> json) {
    final metricsRaw = json['metrics'];
    final metrics = metricsRaw is Map
        ? Map<String, dynamic>.from(metricsRaw)
        : <String, dynamic>{};

    return TradingBacktestCostStressRun(
      feeMultiplier: _asDouble(json['fee_multiplier']),
      feeBps: _asDouble(json['fee_bps']),
      slippageBps: _asDouble(json['slippage_bps']),
      totalReturnPct: _asDouble(metrics['total_return_pct']),
      sharpeRatio: _asDouble(metrics['sharpe_ratio']),
      maxDrawdownPct: _asDouble(metrics['max_drawdown_pct']),
    );
  }
}

class TradingBacktestCostStress {
  final List<TradingBacktestCostStressRun> runs;

  TradingBacktestCostStress({required this.runs});

  factory TradingBacktestCostStress.fromJson(Map<String, dynamic> json) {
    final rawRuns = json['runs'] as List<dynamic>? ?? [];
    return TradingBacktestCostStress(
      runs: rawRuns
          .whereType<Map>()
          .map((e) => TradingBacktestCostStressRun.fromJson(
              Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class TimeframeSignal {
  final String timeframe;
  final String direction;
  final int confidence;
  final bool hasError;

  TimeframeSignal({
    required this.timeframe,
    required this.direction,
    required this.confidence,
    required this.hasError,
  });
}

class CorrelationItem {
  final String symbol;
  final double correlation;

  CorrelationItem({
    required this.symbol,
    required this.correlation,
  });
}

class TradingStrategy {
  final String strategyId;
  final String name;
  final String symbol;
  final String description;
  final String status;
  final Map<String, dynamic> entryRules;
  final Map<String, dynamic> exitRules;
  final Map<String, dynamic> stats;

  TradingStrategy({
    required this.strategyId,
    required this.name,
    required this.symbol,
    required this.description,
    required this.status,
    required this.entryRules,
    required this.exitRules,
    required this.stats,
  });

  factory TradingStrategy.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> readMap(dynamic value) {
      if (value is Map<String, dynamic>) return value;
      if (value is Map) return Map<String, dynamic>.from(value);
      return <String, dynamic>{};
    }

    return TradingStrategy(
      strategyId: (json['strategy_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Unnamed strategy').toString(),
      symbol: (json['symbol'] ?? 'HBAR/USDT').toString(),
      description: (json['description'] ?? '').toString(),
      status: (json['status'] ?? 'draft').toString(),
      entryRules: readMap(json['entry_rules']),
      exitRules: readMap(json['exit_rules']),
      stats: readMap(json['stats']),
    );
  }
}

class TradingStrategySignal {
  final String signalId;
  final String strategyId;
  final String symbol;
  final String direction;
  final double entryPrice;
  final double stopLoss;
  final double takeProfit;
  final double confidence;
  final String status;
  final DateTime triggeredAt;
  final List<String> reasons;

  TradingStrategySignal({
    required this.signalId,
    required this.strategyId,
    required this.symbol,
    required this.direction,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit,
    required this.confidence,
    required this.status,
    required this.triggeredAt,
    required this.reasons,
  });

  factory TradingStrategySignal.fromJson(Map<String, dynamic> json) {
    return TradingStrategySignal(
      signalId: (json['signal_id'] ?? json['id'] ?? '').toString(),
      strategyId: (json['strategy_id'] ?? '').toString(),
      symbol: (json['symbol'] ?? '').toString(),
      direction: (json['direction'] ?? 'long').toString(),
      entryPrice: _asDouble(json['entry_price']),
      stopLoss: _asDouble(json['stop_loss']),
      takeProfit: _asDouble(json['take_profit']),
      confidence: _asDouble(json['confidence']),
      status: (json['status'] ?? 'pending').toString(),
      triggeredAt: _asDateTime(json['triggered_at']),
      reasons: (json['reasons'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

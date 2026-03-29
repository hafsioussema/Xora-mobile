import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/trading_models.dart';
import '../repositories/trading_repository.dart';

final tradingRepositoryProvider = Provider<TradingRepository>((ref) {
  return TradingRepository();
});

final tradingOverviewProvider = FutureProvider.autoDispose
    .family<TradingOverviewBundle, ({String symbol, String timeframe})>(
        (ref, query) {
  final repository = ref.watch(tradingRepositoryProvider);
  return repository.getOverview(query.symbol, query.timeframe);
});

final tradingSignalsProvider = FutureProvider.autoDispose
    .family<List<TimeframeSignal>, String>((ref, symbol) {
  final repository = ref.watch(tradingRepositoryProvider);
  return repository.getMultiTimeframeSignals(symbol);
});

final tradingCorrelationProvider = FutureProvider.autoDispose
    .family<List<CorrelationItem>, String>((ref, symbol) {
  final repository = ref.watch(tradingRepositoryProvider);
  return repository.getCorrelations(symbol);
});

const _unset = Object();

class TradingChatState {
  final List<TradingSession> sessions;
  final String? activeSessionId;
  final List<TradingMessage> messages;
  final bool loadingSessions;
  final bool loadingMessages;
  final bool sending;
  final TradingPortfolio? portfolio;
  final bool portfolioLoading;
  final String? error;
  final bool initialized;

  const TradingChatState({
    required this.sessions,
    required this.activeSessionId,
    required this.messages,
    required this.loadingSessions,
    required this.loadingMessages,
    required this.sending,
    required this.portfolio,
    required this.portfolioLoading,
    required this.error,
    required this.initialized,
  });

  factory TradingChatState.initial() {
    return const TradingChatState(
      sessions: [],
      activeSessionId: null,
      messages: [],
      loadingSessions: false,
      loadingMessages: false,
      sending: false,
      portfolio: null,
      portfolioLoading: false,
      error: null,
      initialized: false,
    );
  }

  TradingChatState copyWith({
    List<TradingSession>? sessions,
    Object? activeSessionId = _unset,
    List<TradingMessage>? messages,
    bool? loadingSessions,
    bool? loadingMessages,
    bool? sending,
    Object? portfolio = _unset,
    bool? portfolioLoading,
    Object? error = _unset,
    bool? initialized,
  }) {
    return TradingChatState(
      sessions: sessions ?? this.sessions,
      activeSessionId: identical(activeSessionId, _unset)
          ? this.activeSessionId
          : activeSessionId as String?,
      messages: messages ?? this.messages,
      loadingSessions: loadingSessions ?? this.loadingSessions,
      loadingMessages: loadingMessages ?? this.loadingMessages,
      sending: sending ?? this.sending,
      portfolio: identical(portfolio, _unset)
          ? this.portfolio
          : portfolio as TradingPortfolio?,
      portfolioLoading: portfolioLoading ?? this.portfolioLoading,
      error: identical(error, _unset) ? this.error : error as String?,
      initialized: initialized ?? this.initialized,
    );
  }
}

class TradingChatNotifier extends StateNotifier<TradingChatState> {
  final TradingRepository _repository;

  static const _userId = 'default';

  TradingChatNotifier(this._repository) : super(TradingChatState.initial());

  Future<void> initialize() async {
    if (state.initialized) return;
    state = state.copyWith(initialized: true);
    await Future.wait([
      loadSessions(openFirst: true),
      refreshPortfolio(),
    ]);
  }

  Future<void> loadSessions({bool openFirst = false}) async {
    state = state.copyWith(loadingSessions: true, error: null);
    try {
      final sessions = await _repository.listChatSessions(userId: _userId);
      final activeId = state.activeSessionId;

      state = state.copyWith(
        sessions: sessions,
        loadingSessions: false,
      );

      if (!openFirst) return;
      if (sessions.isEmpty) {
        state = state.copyWith(
          activeSessionId: null,
          messages: [],
        );
        return;
      }

      final shouldKeepCurrent =
          activeId != null && sessions.any((s) => s.sessionId == activeId);
      final targetSession =
          shouldKeepCurrent ? activeId : sessions.first.sessionId;
      await openSession(targetSession);
    } catch (e) {
      state = state.copyWith(
        loadingSessions: false,
        error: e.toString(),
      );
    }
  }

  Future<void> openSession(String sessionId) async {
    if (sessionId.isEmpty) return;
    state = state.copyWith(
      activeSessionId: sessionId,
      loadingMessages: true,
      error: null,
    );
    try {
      final detail =
          await _repository.getChatSession(sessionId, userId: _userId);
      state = state.copyWith(
        activeSessionId: sessionId,
        messages: detail.messages,
        loadingMessages: false,
      );
    } catch (e) {
      state = state.copyWith(
        loadingMessages: false,
        error: e.toString(),
      );
    }
  }

  Future<void> createNewSession() async {
    try {
      final created = await _repository.createChatSession(userId: _userId);
      if (created == null) return;
      state = state.copyWith(
        activeSessionId: created.sessionId,
        messages: [],
      );
      await loadSessions(openFirst: false);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> sendMessage(String input) async {
    final text = input.trim();
    if (text.isEmpty || state.sending) return;

    final userMessage = TradingMessage(
      id: 'u-${DateTime.now().millisecondsSinceEpoch}',
      role: TradingMessageRole.user,
      content: text,
      timestamp: DateTime.now(),
    );
    final withUserMessage = [...state.messages, userMessage];
    state = state.copyWith(
      messages: withUserMessage,
      sending: true,
      error: null,
    );

    try {
      final history = withUserMessage
          .skip(withUserMessage.length > 12 ? withUserMessage.length - 12 : 0)
          .map((m) => m.toHistoryMap())
          .toList();

      final response = await _repository.sendMessage(
        message: text,
        history: history,
        userId: _userId,
        sessionId: state.activeSessionId,
      );

      final assistantMessage = TradingMessage(
        id: 'a-${DateTime.now().millisecondsSinceEpoch}',
        role: TradingMessageRole.assistant,
        content: _sanitizeAssistantText(response.response),
        timestamp: DateTime.now(),
        engine: response.engine,
        confidence: response.confidence,
        sources: response.sources,
        tool: response.tool,
        toolOutput: response.toolOutput,
        thought: response.thought,
      );

      final sessionId = response.sessionId ?? state.activeSessionId;
      state = state.copyWith(
        activeSessionId: sessionId,
        messages: [...withUserMessage, assistantMessage],
        sending: false,
      );

      if (['buy', 'sell', 'portfolio', 'reset'].contains(response.tool)) {
        await refreshPortfolio();
      }
      await loadSessions(openFirst: false);
    } catch (e) {
      final errorMessage = TradingMessage(
        id: 'e-${DateTime.now().millisecondsSinceEpoch}',
        role: TradingMessageRole.assistant,
        content: 'Backend error: ${e.toString()}',
        timestamp: DateTime.now(),
      );
      state = state.copyWith(
        messages: [...withUserMessage, errorMessage],
        sending: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refreshPortfolio() async {
    state = state.copyWith(portfolioLoading: true);
    final portfolio = await _repository.getSandboxPortfolio(userId: _userId);
    state = state.copyWith(
      portfolioLoading: false,
      portfolio: portfolio,
    );
  }

  Future<void> resetSandbox() async {
    try {
      await _repository.resetSandbox(userId: _userId);
      await refreshPortfolio();
      final resetMessage = TradingMessage(
        id: 'sys-${DateTime.now().millisecondsSinceEpoch}',
        role: TradingMessageRole.assistant,
        content: 'Sandbox portfolio reset to \$10,000 USDT.',
        timestamp: DateTime.now(),
      );
      state = state.copyWith(messages: [...state.messages, resetMessage]);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  String _sanitizeAssistantText(String text) {
    if (text.isEmpty) return text;
    final trimmed = text.trimLeft();
    if (trimmed.startsWith('TOOL:')) {
      final parts = trimmed.split('\n');
      if (parts.length > 1) {
        return parts.skip(1).join('\n').trim();
      }
    }
    return trimmed;
  }
}

final tradingChatProvider =
    StateNotifierProvider.autoDispose<TradingChatNotifier, TradingChatState>(
        (ref) {
  final notifier = TradingChatNotifier(ref.watch(tradingRepositoryProvider));
  notifier.initialize();
  return notifier;
});

class TradingBacktestState {
  final bool loadingHistory;
  final bool running;
  final bool refreshingMarketData;
  final List<TradingBacktestResult> history;
  final TradingBacktestResult? latestResult;
  final TradingBacktestReliability? reliability;
  final TradingBacktestCostStress? costStress;
  final String? error;

  const TradingBacktestState({
    required this.loadingHistory,
    required this.running,
    required this.refreshingMarketData,
    required this.history,
    required this.latestResult,
    required this.reliability,
    required this.costStress,
    required this.error,
  });

  factory TradingBacktestState.initial() {
    return const TradingBacktestState(
      loadingHistory: false,
      running: false,
      refreshingMarketData: false,
      history: [],
      latestResult: null,
      reliability: null,
      costStress: null,
      error: null,
    );
  }

  TradingBacktestState copyWith({
    bool? loadingHistory,
    bool? running,
    bool? refreshingMarketData,
    List<TradingBacktestResult>? history,
    Object? latestResult = _unset,
    Object? reliability = _unset,
    Object? costStress = _unset,
    Object? error = _unset,
  }) {
    return TradingBacktestState(
      loadingHistory: loadingHistory ?? this.loadingHistory,
      running: running ?? this.running,
      refreshingMarketData: refreshingMarketData ?? this.refreshingMarketData,
      history: history ?? this.history,
      latestResult: identical(latestResult, _unset)
          ? this.latestResult
          : latestResult as TradingBacktestResult?,
      reliability: identical(reliability, _unset)
          ? this.reliability
          : reliability as TradingBacktestReliability?,
      costStress: identical(costStress, _unset)
          ? this.costStress
          : costStress as TradingBacktestCostStress?,
      error: identical(error, _unset) ? this.error : error as String?,
    );
  }
}

class TradingBacktestNotifier extends StateNotifier<TradingBacktestState> {
  final TradingRepository _repository;

  TradingBacktestNotifier(this._repository)
      : super(TradingBacktestState.initial());

  Future<void> loadHistory({
    String timeframe = '1h',
    bool showLoading = true,
  }) async {
    if (showLoading) {
      state = state.copyWith(loadingHistory: true, error: null);
    }
    try {
      final all = await _repository.getBacktestResults(limit: 30);
      final filtered = all.where((r) => r.timeframe == timeframe).toList();
      final latest = state.latestResult;
      final shouldClearLatest = latest != null && latest.timeframe != timeframe;
      state = state.copyWith(
        loadingHistory: false,
        history: filtered,
        latestResult: shouldClearLatest ? null : latest,
      );
    } catch (e) {
      state = state.copyWith(
        loadingHistory: false,
        error: e.toString(),
      );
    }
  }

  Future<void> runBacktest({
    required String strategyName,
    required String symbol,
    required String timeframe,
    required bool walkForward,
    required double initialCapital,
    required double stopLossPct,
    required double takeProfitPct,
    double feeBps = 10.0,
    double slippageBps = 0.0,
    String intrabarSequence = 'auto',
  }) async {
    state = state.copyWith(
      running: true,
      error: null,
      reliability: null,
      costStress: null,
    );
    try {
      final parameters = {
        'initial_capital': initialCapital,
        'stop_loss_pct': stopLossPct,
        'take_profit_pct': takeProfitPct,
        'fee_bps': feeBps,
        'slippage_bps': slippageBps,
        'intrabar_sequence': intrabarSequence,
      };

      final result = await _repository.runBacktest(
        strategyName: strategyName,
        symbol: symbol,
        timeframe: timeframe,
        walkForward: walkForward,
        parameters: parameters,
      );

      TradingBacktestReliability? reliability;
      TradingBacktestCostStress? costStress;
      try {
        final extraData = await Future.wait([
          _repository.getBacktestReliability(
            symbol: symbol,
            timeframe: timeframe,
            parameters: parameters,
          ),
          _repository.runBacktestCostStress(
            symbol: symbol,
            timeframe: timeframe,
            parameters: parameters,
          ),
        ]);
        reliability = extraData[0] as TradingBacktestReliability;
        costStress = extraData[1] as TradingBacktestCostStress;
      } catch (_) {
        // Backtest result remains usable even when advanced analytics are unavailable.
      }

      state = state.copyWith(
        running: false,
        latestResult: result,
        reliability: reliability,
        costStress: costStress,
      );
      await loadHistory(timeframe: timeframe, showLoading: false);
    } catch (e) {
      state = state.copyWith(
        running: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refreshMarketData({
    required String symbol,
    required String timeframe,
  }) async {
    state = state.copyWith(refreshingMarketData: true, error: null);
    try {
      await _repository.refreshMarketData(symbol: symbol, timeframe: timeframe);
      state = state.copyWith(refreshingMarketData: false);
    } catch (e) {
      state = state.copyWith(
        refreshingMarketData: false,
        error: e.toString(),
      );
    }
  }

  Future<void> deleteBacktest(String backtestId) async {
    try {
      await _repository.deleteBacktest(backtestId);
      final nextHistory =
          state.history.where((h) => h.resolvedId != backtestId).toList();
      final latest = state.latestResult;
      state = state.copyWith(
        history: nextHistory,
        latestResult:
            latest != null && latest.resolvedId == backtestId ? null : latest,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> clearHistory() async {
    try {
      await _repository.deleteBacktestHistory();
      state = state.copyWith(
        history: [],
        latestResult: null,
        reliability: null,
        costStress: null,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final tradingBacktestProvider = StateNotifierProvider.autoDispose<
    TradingBacktestNotifier, TradingBacktestState>((ref) {
  final notifier =
      TradingBacktestNotifier(ref.watch(tradingRepositoryProvider));
  notifier.loadHistory();
  return notifier;
});

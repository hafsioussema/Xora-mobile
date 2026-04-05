import 'dart:async';
import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/animated_background.dart';
import '../../../widgets/glass_card.dart';
import '../models/trading_models.dart';
import '../providers/trading_providers.dart';

enum TradingAssistantTab { chat, overview, backtest, sandbox, strategies }

class TradingAssistantScreen extends ConsumerStatefulWidget {
  const TradingAssistantScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<TradingAssistantScreen> createState() =>
      _TradingAssistantScreenState();
}

class _TradingAssistantScreenState
    extends ConsumerState<TradingAssistantScreen> {
  static const List<String> _symbols = [
    'HBAR/USDT',
    'BTC/USDT',
    'ETH/USDT',
    'SOL/USDT'
  ];
  static const List<String> _timeframes = ['5m', '15m', '1h', '4h', '1d'];
  static const List<_QuickPrompt> _quickPrompts = [
    _QuickPrompt(
        label: 'Check Price',
        prompt: 'What is the current price of HBAR?',
        icon: Icons.attach_money),
    _QuickPrompt(
        label: 'AI Prediction',
        prompt: 'What is the AI prediction for HBAR?',
        icon: Icons.psychology_alt),
    _QuickPrompt(
        label: 'Buy 500 HBAR',
        prompt: 'Buy 500 HBAR in my sandbox',
        icon: Icons.shopping_cart_checkout),
    _QuickPrompt(
        label: 'My Portfolio',
        prompt: 'Show my portfolio',
        icon: Icons.account_balance_wallet),
    _QuickPrompt(
        label: 'Risk Analysis',
        prompt: 'What is the risk level for HBAR?',
        icon: Icons.shield_outlined),
    _QuickPrompt(
        label: 'Explain Market',
        prompt: 'Explain the current HBAR market conditions',
        icon: Icons.insights),
  ];

  final TextEditingController _chatController = TextEditingController();
  final TextEditingController _initialCapitalController =
      TextEditingController(text: '10000');
  final TextEditingController _stopLossController =
      TextEditingController(text: '2.0');
  final TextEditingController _takeProfitController =
      TextEditingController(text: '5.0');
  final TextEditingController _feeBpsController =
      TextEditingController(text: '10');
  final TextEditingController _slippageBpsController =
      TextEditingController(text: '0');
  final TextEditingController _sandboxQtyController =
      TextEditingController(text: '100');
  final ScrollController _chatScrollController = ScrollController();
  final NumberFormat _moneyFormat =
      NumberFormat.currency(symbol: '\$', decimalDigits: 2);

  TradingAssistantTab _activeTab = TradingAssistantTab.overview;
  String _symbol = 'HBAR/USDT';
  String _timeframe = '1h';
  String _strategy = 'ml_prediction';
  bool _walkForward = true;
  bool _showMarketControls = false;
  bool _showChatQuickPrompts = false;
  bool _showBacktestAdvanced = false;
  bool _showNetMetrics = true;
  String _intrabarSequence = 'auto';
  bool _showStrategySignals = false;
  String _sandboxSide = 'buy';
  bool _placingSandboxOrder = false;
  String? _sandboxMessage;

  bool _strategiesLoading = false;
  bool _strategiesActionLoading = false;
  String? _strategyMessage;
  List<TradingStrategy> _strategies = [];
  List<TradingStrategySignal> _strategySignals = [];
  String? _selectedStrategyId;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      _refreshPassive();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(tradingBacktestProvider.notifier)
          .loadHistory(timeframe: _timeframe);
      ref.read(tradingChatProvider.notifier).initialize();
      _loadStrategies();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _chatController.dispose();
    _initialCapitalController.dispose();
    _stopLossController.dispose();
    _takeProfitController.dispose();
    _feeBpsController.dispose();
    _slippageBpsController.dispose();
    _sandboxQtyController.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  void _refreshPassive() {
    if (!mounted) return;
    ref.invalidate(
        tradingOverviewProvider((symbol: _symbol, timeframe: _timeframe)));
    ref.invalidate(tradingSignalsProvider(_symbol));
    ref.invalidate(tradingCorrelationProvider(_symbol));
    ref.read(tradingChatProvider.notifier).refreshPortfolio();
    if (_selectedStrategyId != null && _selectedStrategyId!.isNotEmpty) {
      _loadStrategySignals(_selectedStrategyId!);
    }
  }

  Future<void> _refreshAll() async {
    _refreshPassive();
    await ref
        .read(tradingBacktestProvider.notifier)
        .loadHistory(timeframe: _timeframe);
  }

  Future<void> _sendChatMessage() async {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;
    _chatController.clear();
    await ref.read(tradingChatProvider.notifier).sendMessage(text);
    _scrollChatToBottom();
  }

  void _scrollChatToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScrollController.hasClients) return;
      _chatScrollController.animateTo(
        _chatScrollController.position.maxScrollExtent + 48,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _runBacktest() async {
    final initialCapital =
        double.tryParse(_initialCapitalController.text) ?? 10000;
    final stopLoss = double.tryParse(_stopLossController.text) ?? 2.0;
    final takeProfit = double.tryParse(_takeProfitController.text) ?? 5.0;
    final feeBps = double.tryParse(_feeBpsController.text) ?? 10.0;
    final slippageBps = double.tryParse(_slippageBpsController.text) ?? 0.0;

    await ref.read(tradingBacktestProvider.notifier).runBacktest(
          strategyName: _strategy,
          symbol: _symbol,
          timeframe: _timeframe,
          walkForward: _walkForward,
          initialCapital: initialCapital,
          stopLossPct: stopLoss,
          takeProfitPct: takeProfit,
          feeBps: feeBps,
          slippageBps: slippageBps,
          intrabarSequence: _intrabarSequence,
        );
  }

  Future<void> _askAiFromContext(String prompt) async {
    setState(() => _activeTab = TradingAssistantTab.chat);
    await ref.read(tradingChatProvider.notifier).sendMessage(prompt);
    _scrollChatToBottom();
  }

  Future<void> _placeSandboxOrder() async {
    final qty = double.tryParse(_sandboxQtyController.text.trim()) ?? 0;
    if (qty <= 0) {
      setState(() => _sandboxMessage = 'Enter a valid quantity first.');
      return;
    }

    setState(() {
      _placingSandboxOrder = true;
      _sandboxMessage = null;
    });

    try {
      await ref.read(tradingRepositoryProvider).placeSandboxOrder(
            side: _sandboxSide,
            quantity: qty,
            symbol: _symbol,
            currentPrice: null,
          );

      await ref.read(tradingChatProvider.notifier).refreshPortfolio();
      setState(() {
        _sandboxMessage =
            'Order placed: ${_sandboxSide.toUpperCase()} ${qty.toStringAsFixed(2)} ${_symbol.split('/').first}';
      });
    } catch (e) {
      setState(() => _sandboxMessage = 'Sandbox order failed: $e');
    } finally {
      if (mounted) {
        setState(() => _placingSandboxOrder = false);
      }
    }
  }

  Future<void> _loadStrategies() async {
    setState(() {
      _strategiesLoading = true;
      _strategyMessage = null;
    });

    try {
      final strategies =
          await ref.read(tradingRepositoryProvider).listStrategies();
      setState(() {
        _strategies = strategies;
        if (_selectedStrategyId == null && strategies.isNotEmpty) {
          _selectedStrategyId = strategies.first.strategyId;
        }
      });

      if (_selectedStrategyId != null && _selectedStrategyId!.isNotEmpty) {
        await _loadStrategySignals(_selectedStrategyId!);
      }
    } catch (e) {
      setState(() => _strategyMessage = 'Failed to load strategies: $e');
    } finally {
      if (mounted) {
        setState(() => _strategiesLoading = false);
      }
    }
  }

  Future<void> _loadStrategySignals(String strategyId) async {
    try {
      final signals = await ref
          .read(tradingRepositoryProvider)
          .getStrategySignals(strategyId);
      if (!mounted) return;
      setState(() => _strategySignals = signals);
    } catch (e) {
      if (!mounted) return;
      setState(() => _strategyMessage = 'Failed to load signals: $e');
    }
  }

  Future<void> _toggleStrategy(TradingStrategy strategy) async {
    setState(() {
      _strategiesActionLoading = true;
      _strategyMessage = null;
    });

    try {
      if (strategy.status.toLowerCase() == 'active') {
        await ref
            .read(tradingRepositoryProvider)
            .disableStrategy(strategy.strategyId);
      } else {
        await ref
            .read(tradingRepositoryProvider)
            .enableStrategy(strategy.strategyId);
      }
      await _loadStrategies();
      setState(() => _strategyMessage = 'Strategy updated successfully.');
    } catch (e) {
      setState(() => _strategyMessage = 'Strategy update failed: $e');
    } finally {
      if (mounted) {
        setState(() => _strategiesActionLoading = false);
      }
    }
  }

  Future<void> _evaluateStrategy(String strategyId) async {
    setState(() {
      _strategiesActionLoading = true;
      _strategyMessage = null;
    });
    try {
      await ref.read(tradingRepositoryProvider).evaluateStrategy(strategyId);
      await _loadStrategySignals(strategyId);
      await _loadStrategies();
      setState(
          () => _strategyMessage = 'Strategy evaluated. Signals refreshed.');
    } catch (e) {
      setState(() => _strategyMessage = 'Evaluation failed: $e');
    } finally {
      if (mounted) {
        setState(() => _strategiesActionLoading = false);
      }
    }
  }

  Future<void> _confirmStrategySignal(
      String signalId, bool confirm, String strategyId) async {
    try {
      await ref.read(tradingRepositoryProvider).confirmSignal(
            signalId,
            confirm: confirm,
          );
      await _loadStrategySignals(strategyId);
      setState(() =>
          _strategyMessage = confirm ? 'Signal confirmed.' : 'Signal skipped.');
    } catch (e) {
      setState(() => _strategyMessage = 'Failed to confirm signal: $e');
    }
  }

  Color _directionColor(String direction) {
    final value = direction.toLowerCase();
    if (value == 'bullish') return AppTheme.neonGreen;
    if (value == 'bearish') return AppTheme.neonMagenta;
    return AppTheme.textTertiary;
  }

  IconData _directionIcon(String direction) {
    final value = direction.toLowerCase();
    if (value == 'bullish') return Icons.trending_up;
    if (value == 'bearish') return Icons.trending_down;
    return Icons.remove;
  }

  Color _riskColor(String riskLevel) {
    final value = riskLevel.toLowerCase();
    if (value == 'low') return AppTheme.neonGreen;
    if (value == 'high' || value == 'critical') return AppTheme.neonMagenta;
    return AppTheme.neonOrange;
  }

  String _formatMoney(double value, {int decimals = 2}) {
    final f = NumberFormat.currency(symbol: '\$', decimalDigits: decimals);
    return f.format(value);
  }

  Future<void> _confirmClearHistory() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.cardSurface,
          title: Text(
            'Clear all backtests?',
            style: GoogleFonts.inter(color: AppTheme.textPrimary),
          ),
          content: Text(
            'This action permanently deletes all backtest history.',
            style: GoogleFonts.inter(color: AppTheme.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel',
                  style: TextStyle(color: AppTheme.textSecondary)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete',
                  style: TextStyle(color: AppTheme.neonMagenta)),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      await ref.read(tradingBacktestProvider.notifier).clearHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(
      tradingOverviewProvider((symbol: _symbol, timeframe: _timeframe)),
    );
    final chatState = ref.watch(tradingChatProvider);
    final backtestState = ref.watch(tradingBacktestProvider);

    ref.listen<TradingChatState>(tradingChatProvider, (previous, next) {
      final previousLength = previous?.messages.length ?? 0;
      if (next.messages.length > previousLength) {
        _scrollChatToBottom();
      }
    });

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedBackground()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  _buildHeader(
                      overviewAsync.valueOrNull?.backendOnline ?? false,
                      overviewAsync.valueOrNull?.fetchedAt),
                  const SizedBox(height: 12),
                  _buildMarketControls(),
                  const SizedBox(height: 12),
                  _buildTabBar(),
                  const SizedBox(height: 12),
                  Expanded(
                    child: switch (_activeTab) {
                      TradingAssistantTab.chat => _buildChatTab(chatState),
                      TradingAssistantTab.overview =>
                        _buildOverviewTab(overviewAsync),
                      TradingAssistantTab.backtest =>
                        _buildBacktestTab(backtestState),
                      TradingAssistantTab.sandbox =>
                        _buildSandboxTab(chatState),
                      TradingAssistantTab.strategies => _buildStrategiesTab(),
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool backendOnline, DateTime? updatedAt) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppTheme.glassBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new,
              color: AppTheme.textSecondary,
              size: 15,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AI Trading Assistant',
                style: GoogleFonts.spaceGrotesk(
                  color: AppTheme.textPrimary,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                updatedAt == null
                    ? 'Real-time market intelligence'
                    : 'Updated ${DateFormat.Hm().format(updatedAt)}',
                style: GoogleFonts.inter(
                  color: AppTheme.textTertiary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: (backendOnline ? AppTheme.neonGreen : AppTheme.neonMagenta)
                .withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: (backendOnline ? AppTheme.neonGreen : AppTheme.neonMagenta)
                  .withOpacity(0.45),
            ),
          ),
          child: Row(
            children: [
              Icon(
                backendOnline
                    ? Icons.wifi_tethering
                    : Icons.wifi_tethering_error_rounded,
                size: 14,
                color:
                    backendOnline ? AppTheme.neonGreen : AppTheme.neonMagenta,
              ),
              const SizedBox(width: 5),
              Text(
                backendOnline ? 'ONLINE' : 'OFFLINE',
                style: GoogleFonts.jetBrainsMono(
                  color:
                      backendOnline ? AppTheme.neonGreen : AppTheme.neonMagenta,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMarketControls() {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _symbol,
                      style: GoogleFonts.inter(
                        color: AppTheme.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Timeframe $_timeframe',
                      style: const TextStyle(
                        color: AppTheme.textTertiary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _refreshAll,
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.glassBorder),
                    color: AppTheme.bgSecondary.withOpacity(0.6),
                  ),
                  child: const Icon(Icons.refresh,
                      color: AppTheme.neonCyan, size: 18),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () =>
                    setState(() => _showMarketControls = !_showMarketControls),
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.glassBorder),
                    color: AppTheme.bgSecondary.withOpacity(0.6),
                  ),
                  child: Icon(
                    _showMarketControls ? Icons.expand_less : Icons.tune,
                    color: AppTheme.textSecondary,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 180),
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                children: [
                  _buildDropdown(
                    value: _symbol,
                    values: _symbols,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _symbol = value);
                    },
                  ),
                  const SizedBox(height: 8),
                  _buildDropdown(
                    value: _timeframe,
                    values: _timeframes,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _timeframe = value);
                      ref
                          .read(tradingBacktestProvider.notifier)
                          .loadHistory(timeframe: value);
                    },
                  ),
                ],
              ),
            ),
            crossFadeState: _showMarketControls
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> values,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.bgSecondary.withOpacity(0.7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          onChanged: onChanged,
          dropdownColor: AppTheme.cardSurface,
          isExpanded: true,
          style: GoogleFonts.inter(
            color: AppTheme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          items: values
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(item),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    Widget buildTab(TradingAssistantTab tab, String label, IconData icon) {
      final active = _activeTab == tab;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _activeTab = tab),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              gradient: active ? AppTheme.primaryGradient : null,
              color: active ? null : AppTheme.bgSecondary.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: active
                    ? AppTheme.neonCyan.withOpacity(0.3)
                    : AppTheme.glassBorder,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: active ? Colors.white : AppTheme.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    color: active ? Colors.white : AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          SizedBox(
            width: 128,
            child: buildTab(TradingAssistantTab.chat, 'Assistant',
                Icons.smart_toy_outlined),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 128,
            child: buildTab(TradingAssistantTab.overview, 'Overview',
                Icons.bar_chart_rounded),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 128,
            child: buildTab(TradingAssistantTab.backtest, 'Backtest',
                Icons.science_outlined),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 128,
            child: buildTab(TradingAssistantTab.sandbox, 'Sandbox',
                Icons.account_balance_wallet_outlined),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 128,
            child: buildTab(TradingAssistantTab.strategies, 'Strategies',
                Icons.bolt_outlined),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(AsyncValue<TradingOverviewBundle> overviewAsync) {
    final signalsAsync = ref.watch(tradingSignalsProvider(_symbol));
    final correlationsAsync = ref.watch(tradingCorrelationProvider(_symbol));
    final portfolio = ref.watch(tradingChatProvider.select((s) => s.portfolio));
    final portfolioLoading =
        ref.watch(tradingChatProvider.select((s) => s.portfolioLoading));

    if (overviewAsync.isLoading && overviewAsync.valueOrNull == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.neonCyan),
      );
    }

    if (overviewAsync.hasError && overviewAsync.valueOrNull == null) {
      return Center(
        child: GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  color: AppTheme.neonMagenta, size: 40),
              const SizedBox(height: 10),
              const Text(
                'Failed to load trading overview',
                style: TextStyle(color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _refreshAll,
                child: const Text('Retry',
                    style: TextStyle(color: AppTheme.neonCyan)),
              ),
            ],
          ),
        ),
      );
    }

    final data = overviewAsync.valueOrNull;
    if (data == null) {
      return const SizedBox.shrink();
    }

    return RefreshIndicator(
      onRefresh: _refreshAll,
      color: AppTheme.neonCyan,
      backgroundColor: AppTheme.bgSecondary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildPriceChartCard(data.candles),
          const SizedBox(height: 12),
          _buildPredictionCard(data.prediction),
          const SizedBox(height: 12),
          _buildRiskCard(data.risk),
          const SizedBox(height: 12),
          _buildFeatureImportanceCard(data.explanation),
          const SizedBox(height: 12),
          _buildSignalsCard(signalsAsync),
          const SizedBox(height: 12),
          _buildCorrelationCard(correlationsAsync),
          const SizedBox(height: 12),
          _buildAlertsCard(data.alerts),
          const SizedBox(height: 12),
          _buildPortfolioCard(portfolio, portfolioLoading),
          const SizedBox(height: 18),
        ],
      ),
    );
  }

  Widget _buildPriceChartCard(List<TradingCandle> candles) {
    final last = candles.isNotEmpty ? candles.last : null;
    final first = candles.isNotEmpty ? candles.first : null;
    final changePct = (last != null && first != null && first.open != 0)
        ? ((last.close - first.open) / first.open) * 100
        : 0.0;
    final isPositive = changePct >= 0;
    final totalVolume = candles.fold<double>(0, (sum, c) => sum + c.volume);

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.show_chart, color: AppTheme.neonCyan, size: 18),
              const SizedBox(width: 8),
              Text(
                'Price Chart',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (last != null)
                Text(
                  _formatMoney(last.close, decimals: last.close < 1 ? 4 : 2),
                  style: GoogleFonts.jetBrainsMono(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                isPositive ? Icons.trending_up : Icons.trending_down,
                color: isPositive ? AppTheme.neonGreen : AppTheme.neonMagenta,
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                '${isPositive ? '+' : ''}${changePct.toStringAsFixed(2)}%',
                style: TextStyle(
                  color: isPositive ? AppTheme.neonGreen : AppTheme.neonMagenta,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Vol ${NumberFormat.compact().format(totalVolume)}',
                style:
                    const TextStyle(color: AppTheme.textTertiary, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (candles.length < 2)
            const SizedBox(
              height: 170,
              child: Center(
                child: Text(
                  'No candle data available',
                  style: TextStyle(color: AppTheme.textTertiary),
                ),
              ),
            )
          else
            SizedBox(
              height: 170,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: (candles.length - 1).toDouble(),
                  minY: candles.map((e) => e.close).reduce(min) * 0.995,
                  maxY: candles.map((e) => e.close).reduce(max) * 1.005,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval:
                        ((candles.map((e) => e.close).reduce(max) -
                                    candles.map((e) => e.close).reduce(min)) /
                                4)
                            .abs(),
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: AppTheme.glassBorder,
                      strokeWidth: 0.6,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      isCurved: true,
                      barWidth: 2,
                      color: isPositive
                          ? AppTheme.neonGreen
                          : AppTheme.neonMagenta,
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [
                            (isPositive
                                    ? AppTheme.neonGreen
                                    : AppTheme.neonMagenta)
                                .withOpacity(0.18),
                            Colors.transparent,
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      dotData: const FlDotData(show: false),
                      spots: candles
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value.close))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPredictionCard(TradingPrediction? prediction) {
    if (prediction == null) {
      return _emptyCard('AI Prediction', 'No prediction available yet.');
    }

    final directionColor = _directionColor(prediction.prediction);
    final confidencePct = (prediction.confidence * 100).clamp(0, 100);

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.psychology_outlined,
                  color: AppTheme.neonPurple, size: 18),
              const SizedBox(width: 8),
              Text(
                'AI Prediction',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: directionColor.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: directionColor.withOpacity(0.6)),
                ),
                child: Row(
                  children: [
                    Icon(_directionIcon(prediction.prediction),
                        size: 13, color: directionColor),
                    const SizedBox(width: 4),
                    Text(
                      prediction.prediction.toUpperCase(),
                      style: TextStyle(
                        color: directionColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: confidencePct / 100,
              backgroundColor: AppTheme.glassBorder,
              valueColor: AlwaysStoppedAnimation<Color>(directionColor),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                '${confidencePct.toStringAsFixed(1)}% confidence',
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12),
              ),
              const Spacer(),
              Text(
                prediction.modelType.isEmpty
                    ? 'model: n/a'
                    : prediction.modelType.toUpperCase(),
                style:
                    const TextStyle(color: AppTheme.textTertiary, fontSize: 11),
              ),
            ],
          ),
          if (prediction.indicators.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (prediction.indicators['rsi'] != null)
                  _indicatorPill('RSI', prediction.indicators['rsi']),
                if (prediction.indicators['macd_histogram'] != null)
                  _indicatorPill(
                      'MACD', prediction.indicators['macd_histogram']),
                if (prediction.indicators['bb_percent_b'] != null)
                  _indicatorPill(
                      'BB %B', prediction.indicators['bb_percent_b']),
                if (prediction.indicators['volume_ratio'] != null)
                  _indicatorPill('VOL', prediction.indicators['volume_ratio']),
              ],
            ),
          ],
          if (prediction.reasons.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...prediction.reasons.take(3).map(
                  (reason) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.circle,
                              size: 6, color: AppTheme.textTertiary),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            reason,
                            style: const TextStyle(
                                color: AppTheme.textSecondary, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  Widget _indicatorPill(String label, dynamic value) {
    final numValue = value is num
        ? value.toDouble()
        : double.tryParse(value.toString()) ?? 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.bgSecondary.withOpacity(0.75),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: Text(
        '$label ${numValue.toStringAsFixed(2)}',
        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
      ),
    );
  }

  Widget _buildRiskCard(TradingRiskAssessment? risk) {
    if (risk == null) {
      return _emptyCard(
          'Risk Analysis', 'Risk assessment is not available yet.');
    }

    final color = _riskColor(risk.riskLevel);
    final riskPct = (risk.riskScore * 100).clamp(0, 100);
    final positionSize =
        (risk.positionSizing['position_size'] as num?)?.toDouble();
    final stopLoss = (risk.stopLoss['stop_loss_price'] as num?)?.toDouble();
    final drawdown =
        (risk.drawdown['current_drawdown_pct'] as num?)?.toDouble();

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shield_outlined,
                  color: AppTheme.neonGreen, size: 18),
              const SizedBox(width: 8),
              Text(
                'Risk Analysis',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                risk.riskLevel.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: riskPct / 100,
              backgroundColor: AppTheme.glassBorder,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Composite risk score: ${riskPct.toStringAsFixed(1)}%',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (positionSize != null && positionSize > 0)
                _riskMini('Position Size',
                    '${positionSize.toStringAsFixed(2)} units'),
              if (stopLoss != null && stopLoss > 0)
                _riskMini('Stop Loss', _formatMoney(stopLoss, decimals: 4)),
              if (drawdown != null && drawdown > 0)
                _riskMini('Drawdown', '${drawdown.toStringAsFixed(2)}%'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _riskMini(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.bgSecondary.withOpacity(0.7),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(color: AppTheme.textTertiary, fontSize: 10)),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureImportanceCard(TradingExplanation? explanation) {
    if (explanation == null ||
        (explanation.featureImportances.isEmpty &&
            explanation.narrative.isEmpty)) {
      return _emptyCard('Key Market Drivers', 'No explanation generated yet.');
    }

    final features = explanation.featureImportances;
    final maxImportance =
        features.isEmpty ? 1.0 : features.map((f) => f.importance).reduce(max);

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome,
                  color: AppTheme.neonOrange, size: 18),
              const SizedBox(width: 8),
              Text(
                'Key Market Drivers',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (explanation.narrative.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.neonOrange.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.neonOrange.withOpacity(0.2)),
              ),
              child: Text(
                explanation.narrative,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12, height: 1.4),
              ),
            ),
          ],
          if (features.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...features.take(6).map((feature) {
              final bullish = feature.direction.toLowerCase() == 'positive';
              final color = bullish ? AppTheme.neonGreen : AppTheme.neonMagenta;
              final widthPct = maxImportance == 0
                  ? 0.0
                  : (feature.importance / maxImportance).clamp(0, 1);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _formatFeatureName(feature.featureName),
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          bullish ? 'Bullish' : 'Bearish',
                          style: TextStyle(
                              color: color,
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return Stack(
                          children: [
                            Container(
                              height: 5,
                              width: constraints.maxWidth,
                              decoration: BoxDecoration(
                                color: AppTheme.glassBorder,
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                            Container(
                              height: 5,
                              width: constraints.maxWidth * widthPct,
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    if (feature.interpretation.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        feature.interpretation,
                        style: const TextStyle(
                            color: AppTheme.textTertiary, fontSize: 11),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  String _formatFeatureName(String raw) {
    if (raw.isEmpty) return raw;
    return raw.replaceAll('_', ' ').split(' ').map((part) {
      if (part.isEmpty) return part;
      return '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}';
    }).join(' ');
  }

  Widget _buildSignalsCard(AsyncValue<List<TimeframeSignal>> signalsAsync) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.layers_outlined,
                  color: AppTheme.neonBlue, size: 18),
              const SizedBox(width: 8),
              Text(
                'Multi-Timeframe Confluence',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          signalsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: CircularProgressIndicator(color: AppTheme.neonCyan),
              ),
            ),
            error: (e, _) => Text(
              e.toString(),
              style: const TextStyle(color: AppTheme.neonMagenta, fontSize: 12),
            ),
            data: (signals) {
              if (signals.isEmpty) {
                return const Text(
                  'No multi-timeframe signals yet.',
                  style: TextStyle(color: AppTheme.textTertiary, fontSize: 12),
                );
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: signals.map((signal) {
                  final color = _directionColor(signal.direction);
                  return Container(
                    width: 90,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: color.withOpacity(0.55)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          signal.timeframe,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Icon(_directionIcon(signal.direction),
                            color: color, size: 15),
                        const SizedBox(height: 4),
                        Text(
                          signal.hasError ? '--' : '${signal.confidence}%',
                          style: TextStyle(
                              color: color,
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCorrelationCard(
      AsyncValue<List<CorrelationItem>> correlationsAsync) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.compare_arrows,
                  color: AppTheme.neonPurple, size: 18),
              const SizedBox(width: 8),
              Text(
                'Correlation Engine',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          correlationsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: CircularProgressIndicator(color: AppTheme.neonCyan),
              ),
            ),
            error: (e, _) => Text(
              e.toString(),
              style: const TextStyle(color: AppTheme.neonMagenta, fontSize: 12),
            ),
            data: (items) {
              if (items.isEmpty) {
                return const Text(
                  'No correlation data available.',
                  style: TextStyle(color: AppTheme.textTertiary, fontSize: 12),
                );
              }
              return Column(
                children: items.map((item) {
                  final color = item.correlation >= 0
                      ? (item.correlation > 0.5
                          ? AppTheme.neonGreen
                          : AppTheme.neonCyan)
                      : AppTheme.neonMagenta;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              item.symbol.replaceAll('/USDT', ''),
                              style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.w600),
                            ),
                            const Spacer(),
                            Text(
                              '${item.correlation >= 0 ? '+' : ''}${item.correlation.toStringAsFixed(2)}',
                              style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final width = constraints.maxWidth *
                                item.correlation.abs().clamp(0, 1);
                            return Stack(
                              children: [
                                Container(
                                  height: 5,
                                  width: constraints.maxWidth,
                                  decoration: BoxDecoration(
                                    color: AppTheme.glassBorder,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                ),
                                Container(
                                  height: 5,
                                  width: width,
                                  decoration: BoxDecoration(
                                    color: color,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAlertsCard(List<TradingAlert> alerts) {
    final pending = alerts.where((a) => !a.acknowledged).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_active_outlined,
                  color: AppTheme.neonOrange, size: 18),
              const SizedBox(width: 8),
              Text(
                'Active Alerts',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '${pending.length}',
                style: const TextStyle(
                    color: AppTheme.neonOrange, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (pending.isEmpty)
            const Text(
              'All systems operational.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            )
          else
            ...pending.take(8).map((alert) {
              final isCritical =
                  alert.severity == 'critical' || alert.severity == 'high';
              final color =
                  isCritical ? AppTheme.neonMagenta : AppTheme.neonOrange;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withOpacity(0.5)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                        isCritical
                            ? Icons.warning_amber_rounded
                            : Icons.info_outline,
                        size: 15,
                        color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alert.message,
                            style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 12,
                                height: 1.3),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${alert.symbol} - ${DateFormat.Hm().format(alert.createdAt)}',
                            style: const TextStyle(
                                color: AppTheme.textTertiary, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () async {
                        await ref
                            .read(tradingRepositoryProvider)
                            .acknowledgeAlert(alert.alertId);
                        _refreshPassive();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: color),
                        ),
                        child: const Icon(Icons.check,
                            size: 13, color: AppTheme.textPrimary),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildPortfolioCard(TradingPortfolio? portfolio, bool loading) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_wallet_outlined,
                  color: AppTheme.neonGreen, size: 18),
              const SizedBox(width: 8),
              Text(
                'Sandbox Portfolio',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () =>
                    ref.read(tradingChatProvider.notifier).refreshPortfolio(),
                icon: const Icon(Icons.refresh,
                    color: AppTheme.neonCyan, size: 18),
              ),
            ],
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                  child: CircularProgressIndicator(color: AppTheme.neonCyan)),
            )
          else if (portfolio == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Portfolio not available yet.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            )
          else ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _metricTile(
                      'Total Value',
                      _moneyFormat.format(portfolio.totalValue),
                      AppTheme.neonCyan),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _metricTile(
                    'Total PnL',
                    '${portfolio.totalPnl >= 0 ? '+' : ''}${_moneyFormat.format(portfolio.totalPnl)}',
                    portfolio.totalPnl >= 0
                        ? AppTheme.neonGreen
                        : AppTheme.neonMagenta,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (portfolio.positions.isEmpty)
              const Text(
                'No open positions yet. Try: "Buy 500 HBAR".',
                style: TextStyle(color: AppTheme.textTertiary, fontSize: 11),
              )
            else
              ...portfolio.positions.take(5).map(
                    (position) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${position.symbol}  ${position.amount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  color: AppTheme.textPrimary, fontSize: 12),
                            ),
                          ),
                          Text(
                            '${position.pnl >= 0 ? '+' : ''}${position.pnlPct.toStringAsFixed(2)}%',
                            style: TextStyle(
                              color: position.pnl >= 0
                                  ? AppTheme.neonGreen
                                  : AppTheme.neonMagenta,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ],
        ],
      ),
    );
  }

  Widget _metricTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.textTertiary, fontSize: 10),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(String title, String message) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildBacktestTab(TradingBacktestState state) {
    final result = state.latestResult;
    final metrics = result?.results;
    final netReturnPct = metrics?.totalReturnPct ?? 0;
    TradingBacktestCostStressRun? stressRun1x;
    TradingBacktestCostStressRun? stressRun3x;
    final stressRuns =
        state.costStress?.runs ?? const <TradingBacktestCostStressRun>[];
    for (final run in stressRuns) {
      if ((run.feeMultiplier - 1.0).abs() < 0.01) {
        stressRun1x = run;
      }
      if ((run.feeMultiplier - 3.0).abs() < 0.01) {
        stressRun3x = run;
      }
    }
    final grossReturnEstimate =
        (metrics == null || stressRun1x == null || stressRun3x == null)
            ? netReturnPct
            : netReturnPct +
                (stressRun1x.totalReturnPct - stressRun3x.totalReturnPct).abs();
    final effectiveReturnPct =
        _showNetMetrics ? netReturnPct : grossReturnEstimate;
    final returnPct = effectiveReturnPct;
    final pnlColor = returnPct >= 0 ? AppTheme.neonGreen : AppTheme.neonMagenta;

    return RefreshIndicator(
      onRefresh: () => ref
          .read(tradingBacktestProvider.notifier)
          .loadHistory(timeframe: _timeframe),
      color: AppTheme.neonCyan,
      backgroundColor: AppTheme.bgSecondary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.science_outlined,
                        color: AppTheme.neonBlue, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Run Backtest',
                      style: GoogleFonts.inter(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildDropdown(
                  value: _strategy,
                  values: const ['ml_prediction', 'indicators_backtest'],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _strategy = value);
                  },
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => setState(
                      () => _showBacktestAdvanced = !_showBacktestAdvanced),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        const Icon(Icons.tune,
                            size: 14, color: AppTheme.textSecondary),
                        const SizedBox(width: 6),
                        const Text(
                          'Advanced settings',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          _showBacktestAdvanced
                              ? Icons.expand_less
                              : Icons.expand_more,
                          color: AppTheme.textSecondary,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 180),
                  firstChild: const SizedBox.shrink(),
                  secondChild: Column(
                    children: [
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _inputField(
                                _initialCapitalController, 'Capital (USDT)',
                                isNumber: true),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _inputField(_stopLossController, 'SL %',
                                isNumber: true),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _inputField(_takeProfitController, 'TP %',
                                isNumber: true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: _inputField(
                              _feeBpsController,
                              'Fees (bps)',
                              isNumber: true,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _inputField(
                              _slippageBpsController,
                              'Slippage (bps)',
                              isNumber: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildDropdown(
                        value: _intrabarSequence,
                        values: const ['auto', 'conservative', 'optimistic'],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _intrabarSequence = value);
                        },
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: const Text(
                          'Walk-forward validation',
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 12),
                        ),
                        value: _walkForward,
                        onChanged: (value) =>
                            setState(() => _walkForward = value),
                        activeColor: AppTheme.neonCyan,
                      ),
                    ],
                  ),
                  crossFadeState: _showBacktestAdvanced
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.bgSecondary,
                          foregroundColor: AppTheme.textPrimary,
                          side: const BorderSide(color: AppTheme.glassBorder),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        onPressed: state.refreshingMarketData
                            ? null
                            : () => ref
                                .read(tradingBacktestProvider.notifier)
                                .refreshMarketData(
                                  symbol: _symbol,
                                  timeframe: _timeframe,
                                ),
                        icon: state.refreshingMarketData
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: AppTheme.neonCyan),
                              )
                            : const Icon(Icons.sync, size: 16),
                        label: const Text('Update Data'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.neonBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        onPressed: state.running ? null : _runBacktest,
                        icon: state.running
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.play_arrow, size: 16),
                        label:
                            Text(state.running ? 'Running...' : 'Run Backtest'),
                      ),
                    ),
                  ],
                ),
                if (state.error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    state.error!,
                    style: const TextStyle(
                        color: AppTheme.neonMagenta, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (result != null && metrics != null)
            GlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.analytics_outlined,
                          color: AppTheme.neonGreen, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Backtest Results',
                        style: GoogleFonts.inter(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      if (state.reliability != null)
                        _buildReliabilityBadge(state.reliability!),
                    ],
                  ),
                  if (state.reliability != null &&
                      state.reliability!.interpretation.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      state.reliability!.interpretation,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                        height: 1.3,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        setState(() => _showNetMetrics = !_showNetMetrics);
                      },
                      icon: Icon(
                        _showNetMetrics
                            ? Icons.account_balance_wallet_outlined
                            : Icons.stacked_line_chart,
                        size: 14,
                      ),
                      label: Text(_showNetMetrics
                          ? 'Mode: Net de frais'
                          : 'Mode: Brut'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.neonCyan,
                        side: BorderSide(
                          color: AppTheme.neonCyan.withOpacity(0.45),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _resultChip('Trades', metrics.totalTrades.toString(),
                          AppTheme.neonCyan),
                      _resultChip(
                          'Win Rate',
                          '${(metrics.winRate * 100).toStringAsFixed(1)}%',
                          AppTheme.neonPurple),
                      _resultChip(
                          'Profit Factor',
                          metrics.profitFactor.toStringAsFixed(2),
                          AppTheme.neonOrange),
                      _resultChip(
                          'Sharpe',
                          metrics.sharpeRatio.toStringAsFixed(2),
                          AppTheme.neonBlue),
                      _resultChip(
                        'Return',
                        '${returnPct >= 0 ? '+' : ''}${returnPct.toStringAsFixed(2)}%',
                        pnlColor,
                      ),
                      _resultChip(
                          'Max DD',
                          '${metrics.maxDrawdownPct.toStringAsFixed(2)}%',
                          AppTheme.neonMagenta),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (result.equityCurve.length > 1)
                    SizedBox(
                      height: 150,
                      child: LineChart(
                        LineChartData(
                          minX: 0,
                          maxX: (result.equityCurve.length - 1).toDouble(),
                          minY: result.equityCurve
                                  .map((e) => e.equity)
                                  .reduce(min) *
                              0.99,
                          maxY: result.equityCurve
                                  .map((e) => e.equity)
                                  .reduce(max) *
                              1.01,
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: AppTheme.glassBorder,
                              strokeWidth: 0.5,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: const FlTitlesData(
                            topTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            rightTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                          ),
                          lineBarsData: [
                            LineChartBarData(
                              isCurved: true,
                              barWidth: 2,
                              color: pnlColor,
                              dotData: const FlDotData(show: false),
                              belowBarData: BarAreaData(
                                show: true,
                                gradient: LinearGradient(
                                  colors: [
                                    pnlColor.withOpacity(0.16),
                                    Colors.transparent
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                              spots: result.equityCurve
                                  .asMap()
                                  .entries
                                  .map((e) =>
                                      FlSpot(e.key.toDouble(), e.value.equity))
                                  .toList(),
                            ),
                            LineChartBarData(
                              isCurved: false,
                              barWidth: 1.4,
                              color: AppTheme.neonMagenta.withOpacity(0.9),
                              dotData: const FlDotData(show: false),
                              belowBarData: BarAreaData(
                                show: true,
                                gradient: LinearGradient(
                                  colors: [
                                    AppTheme.neonMagenta.withOpacity(0.22),
                                    Colors.transparent,
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                              spots: () {
                                final points = <FlSpot>[];
                                var rollingPeak = -double.infinity;
                                for (var i = 0;
                                    i < result.equityCurve.length;
                                    i++) {
                                  final value = result.equityCurve[i].equity;
                                  if (value > rollingPeak) {
                                    rollingPeak = value;
                                    points.add(FlSpot.nullSpot);
                                  } else {
                                    points.add(FlSpot(i.toDouble(), value));
                                  }
                                }
                                return points;
                              }(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (result.createdAt != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Executed ${DateFormat.yMMMd().add_Hm().format(result.createdAt!)}',
                      style: const TextStyle(
                          color: AppTheme.textTertiary, fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.history,
                        color: AppTheme.neonPurple, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Backtest History',
                      style: GoogleFonts.inter(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed:
                          state.history.isEmpty ? null : _confirmClearHistory,
                      child: const Text('Clear All',
                          style: TextStyle(
                              color: AppTheme.neonMagenta, fontSize: 12)),
                    ),
                  ],
                ),
                if (state.loadingHistory && state.history.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: AppTheme.neonCyan)),
                  )
                else if (state.history.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'No backtest results for this timeframe.',
                      style:
                          TextStyle(color: AppTheme.textTertiary, fontSize: 12),
                    ),
                  )
                else
                  ...state.history.map((item) {
                    final ret = item.results?.totalReturnPct ?? 0;
                    final retColor =
                        ret >= 0 ? AppTheme.neonGreen : AppTheme.neonMagenta;
                    return Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppTheme.bgSecondary.withOpacity(0.65),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.glassBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.strategyName.isEmpty
                                      ? 'Strategy'
                                      : item.strategyName,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${item.timeframe} - ${(item.results?.totalTrades ?? 0)} trades',
                                  style: const TextStyle(
                                      color: AppTheme.textTertiary,
                                      fontSize: 10),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${ret >= 0 ? '+' : ''}${ret.toStringAsFixed(2)}%',
                            style: TextStyle(
                                color: retColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: item.resolvedId.isEmpty
                                ? null
                                : () => ref
                                    .read(tradingBacktestProvider.notifier)
                                    .deleteBacktest(item.resolvedId),
                            icon: const Icon(Icons.delete_outline,
                                size: 16, color: AppTheme.textTertiary),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }

  Widget _buildSandboxTab(TradingChatState state) {
    final portfolio = state.portfolio;
    final loading = state.portfolioLoading;
    final positions =
        portfolio?.positions ?? const <TradingPortfolioPosition>[];

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(tradingChatProvider.notifier).refreshPortfolio(),
      color: AppTheme.neonCyan,
      backgroundColor: AppTheme.bgSecondary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined,
                        color: AppTheme.neonGreen, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Sandbox Account',
                      style: GoogleFonts.inter(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () =>
                          ref.read(tradingChatProvider.notifier).resetSandbox(),
                      icon: const Icon(Icons.restart_alt,
                          color: AppTheme.neonOrange, size: 18),
                      tooltip: 'Reset sandbox',
                    ),
                  ],
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: AppTheme.neonCyan)),
                  )
                else if (portfolio == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Portfolio not available yet.',
                      style: TextStyle(
                          color: AppTheme.textSecondary, fontSize: 12),
                    ),
                  )
                else ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _metricTile(
                            'Cash',
                            _moneyFormat.format(portfolio.usdtBalance),
                            AppTheme.neonCyan),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _metricTile(
                          'Total Value',
                          _moneyFormat.format(portfolio.totalValue),
                          AppTheme.neonGreen,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.swap_horiz,
                        color: AppTheme.neonPurple, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Place Order',
                      style: GoogleFonts.inter(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _sandboxSide = 'buy'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _sandboxSide == 'buy'
                              ? AppTheme.neonGreen
                              : AppTheme.textSecondary,
                          side: BorderSide(
                            color: _sandboxSide == 'buy'
                                ? AppTheme.neonGreen.withOpacity(0.5)
                                : AppTheme.glassBorder,
                          ),
                          backgroundColor: _sandboxSide == 'buy'
                              ? AppTheme.neonGreen.withOpacity(0.08)
                              : Colors.transparent,
                        ),
                        child: const Text('BUY'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _sandboxSide = 'sell'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _sandboxSide == 'sell'
                              ? AppTheme.neonMagenta
                              : AppTheme.textSecondary,
                          side: BorderSide(
                            color: _sandboxSide == 'sell'
                                ? AppTheme.neonMagenta.withOpacity(0.5)
                                : AppTheme.glassBorder,
                          ),
                          backgroundColor: _sandboxSide == 'sell'
                              ? AppTheme.neonMagenta.withOpacity(0.08)
                              : Colors.transparent,
                        ),
                        child: const Text('SELL'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _inputField(_sandboxQtyController, 'Quantity', isNumber: true),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _placingSandboxOrder ? null : _placeSandboxOrder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.neonBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    icon: _placingSandboxOrder
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.play_arrow, size: 16),
                    label: Text(_placingSandboxOrder
                        ? 'Placing...'
                        : 'Place ${_sandboxSide.toUpperCase()} Order'),
                  ),
                ),
                if (_sandboxMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _sandboxMessage!,
                    style: TextStyle(
                      color: _sandboxMessage!.startsWith('Order')
                          ? AppTheme.neonGreen
                          : AppTheme.neonMagenta,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => _askAiFromContext(
                        'Review my sandbox account for $_symbol and suggest the safest next action before placing any real trade.'),
                    icon: const Icon(Icons.chat_bubble_outline, size: 14),
                    label: const Text('Ask AI about sandbox'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.neonPurple,
                      side: BorderSide(
                          color: AppTheme.neonPurple.withOpacity(0.45)),
                      textStyle: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.pie_chart_outline,
                        color: AppTheme.neonOrange, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Open Positions',
                      style: GoogleFonts.inter(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (positions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'No open positions yet.',
                      style:
                          TextStyle(color: AppTheme.textTertiary, fontSize: 12),
                    ),
                  )
                else
                  ...positions.map(
                    (position) => Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${position.symbol}  ${position.amount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  color: AppTheme.textPrimary, fontSize: 12),
                            ),
                          ),
                          Text(
                            '${position.pnl >= 0 ? '+' : ''}${position.pnlPct.toStringAsFixed(2)}%',
                            style: TextStyle(
                              color: position.pnl >= 0
                                  ? AppTheme.neonGreen
                                  : AppTheme.neonMagenta,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }

  Widget _buildStrategiesTab() {
    TradingStrategy? selected;
    for (final strategy in _strategies) {
      if (strategy.strategyId == _selectedStrategyId) {
        selected = strategy;
        break;
      }
    }

    return RefreshIndicator(
      onRefresh: _loadStrategies,
      color: AppTheme.neonCyan,
      backgroundColor: AppTheme.bgSecondary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.bolt_outlined,
                        color: AppTheme.neonBlue, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Strategies',
                      style: GoogleFonts.inter(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _strategiesLoading ? null : _loadStrategies,
                      icon: const Icon(Icons.refresh,
                          color: AppTheme.neonCyan, size: 18),
                    ),
                  ],
                ),
                if (_strategiesLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: AppTheme.neonCyan)),
                  )
                else if (_strategies.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'No strategies found yet.',
                      style: TextStyle(
                          color: AppTheme.textSecondary, fontSize: 12),
                    ),
                  )
                else
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedStrategyId,
                      isExpanded: true,
                      dropdownColor: AppTheme.cardSurface,
                      style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                      items: _strategies
                          .map((s) => DropdownMenuItem<String>(
                                value: s.strategyId,
                                child: Text(s.name),
                              ))
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        setState(() => _selectedStrategyId = id);
                        _loadStrategySignals(id);
                      },
                    ),
                  ),
                if (_strategyMessage != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _strategyMessage!,
                    style: TextStyle(
                      color: _strategyMessage!.toLowerCase().contains('failed')
                          ? AppTheme.neonMagenta
                          : AppTheme.neonGreen,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => _askAiFromContext(
                        'Help me choose the best strategy for $_symbol on $_timeframe and explain why.'),
                    icon: const Icon(Icons.chat_bubble_outline, size: 14),
                    label: const Text('Ask AI about strategies'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.neonPurple,
                      side: BorderSide(
                          color: AppTheme.neonPurple.withOpacity(0.45)),
                      textStyle: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (selected != null)
            GlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          selected.name,
                          style: GoogleFonts.inter(
                            color: AppTheme.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.glassBorder),
                          color: AppTheme.bgSecondary.withOpacity(0.5),
                        ),
                        child: Text(
                          selected.status.toUpperCase(),
                          style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  if (selected.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      selected.description,
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _strategiesActionLoading
                              ? null
                              : () => _toggleStrategy(selected!),
                          icon: Icon(
                            selected.status.toLowerCase() == 'active'
                                ? Icons.pause_circle_outline
                                : Icons.play_circle_outline,
                            size: 14,
                          ),
                          label: Text(selected.status.toLowerCase() == 'active'
                              ? 'Disable'
                              : 'Enable'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _strategiesActionLoading
                              ? null
                              : () => _evaluateStrategy(selected!.strategyId),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.neonBlue,
                            foregroundColor: Colors.white,
                          ),
                          icon: _strategiesActionLoading
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.bolt, size: 14),
                          label: const Text('Evaluate'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          if (selected != null)
            GlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Signals',
                    style: GoogleFonts.inter(
                      color: AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_strategySignals.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'No recent signals.',
                        style: TextStyle(
                            color: AppTheme.textTertiary, fontSize: 12),
                      ),
                    )
                  else
                    ..._strategySignals.take(10).map((signal) {
                      final bullish = signal.direction.toLowerCase() == 'long';
                      final color =
                          bullish ? AppTheme.neonGreen : AppTheme.neonMagenta;
                      final isPending =
                          signal.status.toLowerCase() == 'pending';

                      return Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.bgSecondary.withOpacity(0.65),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.glassBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: color.withOpacity(0.4)),
                                  ),
                                  child: Text(
                                    signal.direction.toUpperCase(),
                                    style: TextStyle(
                                        color: color,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '@ ${_formatMoney(signal.entryPrice, decimals: signal.entryPrice < 1 ? 4 : 2)}',
                                    style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                                Text(
                                  '${(signal.confidence * 100).toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 11),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'SL ${_formatMoney(signal.stopLoss, decimals: signal.stopLoss < 1 ? 4 : 2)} • TP ${_formatMoney(signal.takeProfit, decimals: signal.takeProfit < 1 ? 4 : 2)}',
                              style: const TextStyle(
                                  color: AppTheme.textTertiary, fontSize: 10),
                            ),
                            if (signal.reasons.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                signal.reasons.take(2).join(' • '),
                                style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 10),
                              ),
                            ],
                            if (isPending) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  OutlinedButton(
                                    onPressed: () => _confirmStrategySignal(
                                        signal.signalId,
                                        true,
                                        selected!.strategyId),
                                    child: const Text('Confirm'),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: () => _confirmStrategySignal(
                                        signal.signalId,
                                        false,
                                        selected!.strategyId),
                                    child: const Text('Skip'),
                                  ),
                                ],
                              )
                            ],
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }

  Widget _resultChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(color: AppTheme.textTertiary, fontSize: 9)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildReliabilityBadge(TradingBacktestReliability reliability) {
    final grade = reliability.grade.trim().toUpperCase();
    final color = switch (grade) {
      'A' => AppTheme.neonGreen,
      'B' => AppTheme.neonCyan,
      'C' => AppTheme.neonOrange,
      'D' => const Color(0xFFFF8C42),
      'F' => AppTheme.neonMagenta,
      _ => AppTheme.textSecondary,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.55)),
      ),
      child: Text(
        '$grade (${reliability.score.toStringAsFixed(0)})',
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _inputField(TextEditingController controller, String hint,
      {bool isNumber = false}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppTheme.textTertiary, fontSize: 12),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ),
    );
  }

  Widget _buildChatTab(TradingChatState state) {
    final canSend = !state.sending && _chatController.text.trim().isNotEmpty;

    return Column(
      children: [
        GlassCard(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: state.sessions.isEmpty
                        ? Container(
                            height: 42,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.bgSecondary.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.glassBorder),
                            ),
                            child: const Text(
                              'No chat session yet',
                              style: TextStyle(
                                  color: AppTheme.textTertiary, fontSize: 12),
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.bgSecondary.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.glassBorder),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: state.activeSessionId ??
                                    state.sessions.first.sessionId,
                                onChanged: (id) {
                                  if (id == null) return;
                                  ref
                                      .read(tradingChatProvider.notifier)
                                      .openSession(id);
                                },
                                dropdownColor: AppTheme.cardSurface,
                                isExpanded: true,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                                items: state.sessions
                                    .map(
                                      (session) => DropdownMenuItem<String>(
                                        value: session.sessionId,
                                        child: Text(
                                          session.title.trim().isEmpty
                                              ? 'Untitled chat'
                                              : session.title,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: state.sending
                        ? null
                        : () => ref
                            .read(tradingChatProvider.notifier)
                            .createNewSession(),
                    icon: const Icon(Icons.add_circle_outline,
                        color: AppTheme.neonCyan),
                    tooltip: 'New Chat',
                  ),
                  IconButton(
                    onPressed: state.sending
                        ? null
                        : () => ref
                            .read(tradingChatProvider.notifier)
                            .resetSandbox(),
                    icon: const Icon(Icons.restart_alt,
                        color: AppTheme.neonOrange),
                    tooltip: 'Reset Sandbox',
                  ),
                ],
              ),
              if (state.sessions.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4, left: 2),
                    child: Text(
                      state.sessions
                              .firstWhere(
                                (s) => s.sessionId == state.activeSessionId,
                                orElse: () => state.sessions.first,
                              )
                              .title
                              .trim()
                              .isEmpty
                          ? 'Untitled chat'
                          : state.sessions
                              .firstWhere(
                                (s) => s.sessionId == state.activeSessionId,
                                orElse: () => state.sessions.first,
                              )
                              .title,
                      style: const TextStyle(
                          color: AppTheme.textTertiary, fontSize: 11),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Column(
            children: [
              InkWell(
                onTap: () => setState(
                    () => _showChatQuickPrompts = !_showChatQuickPrompts),
                borderRadius: BorderRadius.circular(10),
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome,
                        size: 14, color: AppTheme.neonCyan),
                    const SizedBox(width: 6),
                    const Text(
                      'Quick prompts',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      _showChatQuickPrompts
                          ? Icons.expand_less
                          : Icons.expand_more,
                      color: AppTheme.textSecondary,
                      size: 18,
                    ),
                  ],
                ),
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 180),
                firstChild: const SizedBox.shrink(),
                secondChild: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemBuilder: (context, index) {
                        final prompt = _quickPrompts[index];
                        return GestureDetector(
                          onTap: () => ref
                              .read(tradingChatProvider.notifier)
                              .sendMessage(prompt.prompt),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.bgSecondary.withOpacity(0.75),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(color: AppTheme.glassBorder),
                            ),
                            child: Row(
                              children: [
                                Icon(prompt.icon,
                                    size: 14, color: AppTheme.neonCyan),
                                const SizedBox(width: 6),
                                Text(prompt.label,
                                    style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 11)),
                              ],
                            ),
                          ),
                        );
                      },
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemCount: _quickPrompts.length,
                    ),
                  ),
                ),
                crossFadeState: _showChatQuickPrompts
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.all(10),
            child: state.loadingMessages
                ? const Center(
                    child: CircularProgressIndicator(color: AppTheme.neonCyan),
                  )
                : state.messages.isEmpty
                    ? const Center(
                        child: Text(
                          'Start a conversation with the trading assistant.',
                          style: TextStyle(color: AppTheme.textTertiary),
                        ),
                      )
                    : ListView.builder(
                        controller: _chatScrollController,
                        itemCount:
                            state.messages.length + (state.sending ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= state.messages.length) {
                            return const Align(
                              alignment: Alignment.centerLeft,
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 6),
                                child: Text(
                                  'Assistant is thinking...',
                                  style: TextStyle(
                                      color: AppTheme.textTertiary,
                                      fontSize: 12),
                                ),
                              ),
                            );
                          }

                          final message = state.messages[index];
                          final isUser =
                              message.role == TradingMessageRole.user;
                          final bubbleColor = isUser
                              ? AppTheme.neonCyan.withOpacity(0.15)
                              : AppTheme.bgSecondary.withOpacity(0.65);

                          return Align(
                            alignment: isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.75),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: bubbleColor,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: isUser
                                      ? AppTheme.neonCyan.withOpacity(0.5)
                                      : AppTheme.glassBorder,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!isUser && message.tool != null)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Text(
                                        'Tool: ${message.tool}',
                                        style: const TextStyle(
                                            color: AppTheme.neonOrange,
                                            fontSize: 10),
                                      ),
                                    ),
                                  Text(
                                    message.content,
                                    style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 13,
                                        height: 1.35),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ),
        const SizedBox(height: 8),
        GlassCard(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatController,
                      minLines: 1,
                      maxLines: 4,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _sendChatMessage(),
                      decoration: const InputDecoration(
                        hintText:
                            'Ask about prices, predictions, or sandbox trades...',
                        hintStyle: TextStyle(fontSize: 12),
                        isDense: true,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                      style: const TextStyle(
                          color: AppTheme.textPrimary, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: canSend ? _sendChatMessage : null,
                    icon: Icon(
                      Icons.send_rounded,
                      color:
                          canSend ? AppTheme.neonCyan : AppTheme.textTertiary,
                    ),
                  ),
                ],
              ),
              if (state.error != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4, left: 2),
                    child: Text(
                      state.error!,
                      style: const TextStyle(
                          color: AppTheme.neonMagenta, fontSize: 10),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickPrompt {
  final String label;
  final String prompt;
  final IconData icon;

  const _QuickPrompt({
    required this.label,
    required this.prompt,
    required this.icon,
  });
}

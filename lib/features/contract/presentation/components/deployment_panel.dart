import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/services/api_service.dart';
import 'package:promptchain_mobile/services/wallet_webview_service.dart';

/// Represents a single constructor input from the contract ABI
class _ConstructorInput {
  final String name;
  final String type;

  _ConstructorInput({required this.name, required this.type});
}

/// Parse constructor inputs from ABI JSON string
List<_ConstructorInput> _getConstructorInputs(String? abi) {
  if (abi == null || abi.isEmpty || abi == '[]') return [];
  try {
    final parsed = jsonDecode(abi);
    if (parsed is! List) return [];
    final ctor = parsed.firstWhere(
      (e) => e is Map && e['type'] == 'constructor',
      orElse: () => null,
    );
    if (ctor == null || ctor['inputs'] == null) return [];
    return (ctor['inputs'] as List).map((inp) {
      return _ConstructorInput(
        name: inp['name'] as String? ?? '',
        type: inp['type'] as String? ?? 'string',
      );
    }).toList();
  } catch (_) {
    return [];
  }
}

/// Best-effort default value for a Solidity type
String _defaultFor(String name, String type) {
  if (type == 'string') {
    if (RegExp(r'name', caseSensitive: false).hasMatch(name)) return 'MyToken';
    if (RegExp(r'symbol', caseSensitive: false).hasMatch(name)) return 'MTK';
    return '';
  }
  if (type.startsWith('uint')) {
    if (RegExp(r'decimal', caseSensitive: false).hasMatch(name)) return '18';
    if (RegExp(r'supply|amount|cap', caseSensitive: false).hasMatch(name)) return '1000000';
    return '0';
  }
  if (type.startsWith('int')) return '0';
  if (type == 'bool') return 'false';
  if (type == 'address') return '0x0000000000000000000000000000000000000000';
  return '';
}

/// Coerce a string value for the Solidity type
dynamic _coerceArg(String value, String type) {
  if (type.startsWith('uint') || type.startsWith('int')) return value;
  if (type == 'bool') return value == 'true' || value == '1';
  if (type == 'address') return value.trim();
  return value;
}

/// Mobile deployment panel — mirrors web DeploymentPanel.tsx
class DeploymentPanel extends StatefulWidget {
  final String code;
  final String? abi;
  final String? bytecode;
  final String contractName;
  final String? walletAccountId;

  const DeploymentPanel({
    super.key,
    required this.code,
    this.abi,
    this.bytecode,
    required this.contractName,
    this.walletAccountId,
  });

  @override
  State<DeploymentPanel> createState() => _DeploymentPanelState();
}

class _DeploymentPanelState extends State<DeploymentPanel> {
  final ApiService _apiService = ApiService();
  final WalletWebViewService _walletService = WalletWebViewService();
  bool _isDeploying = false;
  Map<String, dynamic>? _deploymentResult;
  bool _showCode = false;

  // Network selection (matches web WalletConnector)
  String _selectedNetwork = 'testnet';
  static const _networks = ['testnet', 'mainnet', 'previewnet'];

  // Wallet state
  bool _isConnecting = false;
  bool _isWalletConnected = false;
  String? _walletAddress;
  String? _walletError;

  late List<_ConstructorInput> _constructorInputs;
  late Map<String, TextEditingController> _argControllers;

  @override
  void initState() {
    super.initState();
    _constructorInputs = _getConstructorInputs(widget.abi);
    _argControllers = {};
    for (final inp in _constructorInputs) {
      _argControllers[inp.name] = TextEditingController(
        text: _defaultFor(inp.name, inp.type),
      );
    }
    // Check if wallet is already linked via the WebView service or passed in
    if (widget.walletAccountId != null && widget.walletAccountId!.isNotEmpty) {
      _isWalletConnected = true;
      _walletAddress = widget.walletAccountId;
    } else if (_walletService.isConnected && _walletService.connectedAccountId != null) {
      _isWalletConnected = true;
      _walletAddress = _walletService.connectedAccountId;
    }
  }

  Future<void> _connectWallet() async {
    setState(() { _isConnecting = true; _walletError = null; });
    try {
      // Open the HashConnect WebView screen
      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => _WalletWebViewScreenForDeploy(
            onWalletConnected: (accountId) {
              setState(() {
                _isWalletConnected = true;
                _walletAddress = accountId;
                _isConnecting = false;
              });
            },
          ),
        ),
      );

      if (!mounted) return;

      // If the WebView returned without connecting
      if (result != true && !_isWalletConnected) {
        setState(() { _isConnecting = false; _walletError = 'Connection cancelled'; });
      } else {
        setState(() => _isConnecting = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() { _isConnecting = false; _walletError = e.toString(); });
    }
  }

  Future<void> _disconnectWallet() async {
    _walletService.disconnect();
    setState(() {
      _isWalletConnected = false;
      _walletAddress = null;
    });
  }

  @override
  void didUpdateWidget(covariant DeploymentPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.abi != widget.abi) {
      _constructorInputs = _getConstructorInputs(widget.abi);
      _argControllers.forEach((_, c) => c.dispose());
      _argControllers = {};
      for (final inp in _constructorInputs) {
        _argControllers[inp.name] = TextEditingController(
          text: _defaultFor(inp.name, inp.type),
        );
      }
    }
  }

  @override
  void dispose() {
    _argControllers.forEach((_, c) => c.dispose());
    super.dispose();
  }

  Future<void> _handleDeploy() async {
    if (widget.abi == null || widget.abi == '[]') {
      _showSnackBar('❌ Missing ABI — compile the contract first', isError: true);
      return;
    }
    if (widget.bytecode == null || widget.bytecode == '0x' || widget.bytecode!.replaceAll(RegExp(r'^0x'), '').isEmpty) {
      _showSnackBar('❌ Missing bytecode — compile the contract first', isError: true);
      return;
    }

    if (!_isWalletConnected) {
      _showSnackBar('❌ Please connect your wallet first', isError: true);
      return;
    }

    final orderedArgs = _constructorInputs
        .map((inp) => _coerceArg(_argControllers[inp.name]?.text ?? '', inp.type))
        .toList();

    setState(() {
      _isDeploying = true;
      _deploymentResult = null;
    });

    try {
      final result = await _apiService.deployContract(
        abi: widget.abi!,
        bytecode: widget.bytecode!,
        constructorArgs: orderedArgs,
        network: _selectedNetwork == 'mainnet' ? 'hedera' : 'hedera-$_selectedNetwork',
        accountId: _walletAddress ?? widget.walletAccountId,
      );

      setState(() {
        _deploymentResult = result;
        _isDeploying = false;
      });

      if (result['success'] == true) {
        _showSnackBar('✅ Contract deployed: ${result['contractAddress']}');
      } else {
        _showSnackBar('❌ ${result['error'] ?? 'Deployment failed'}', isError: true);
      }
    } catch (e) {
      setState(() {
        _deploymentResult = {'success': false, 'error': e.toString()};
        _isDeploying = false;
      });
      _showSnackBar('❌ Deployment error: $e', isError: true);
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: isError ? Colors.red.shade800 : AppTheme.neonGreen.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasCompilation = widget.abi != null && widget.abi != '[]' && widget.bytecode != null && widget.bytecode != '0x';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(LucideIcons.rocket, color: AppTheme.neonGreen, size: 20),
              const SizedBox(width: 10),
              const Text(
                'Testnet Deployment (Hedera)',
                style: TextStyle(
                  color: AppTheme.neonGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Step 1: Connect Wallet (matches web WalletConnector)
          _buildSectionHeader('Step 1: Connect Wallet'),
          const SizedBox(height: 8),
          _buildWalletConnector(),
          const SizedBox(height: 20),

          // Step 2: Contract Summary
          _buildSectionHeader('Step 2: Review Contract'),
          const SizedBox(height: 8),
          _buildContractSummary(hasCompilation),
          const SizedBox(height: 8),
          _buildCodeToggle(),
          const SizedBox(height: 20),

          // Step 3: Constructor Args (if any)
          if (_constructorInputs.isNotEmpty && !(_deploymentResult?['success'] == true)) ...[
            _buildSectionHeader('Step 3: Configure Parameters'),
            const SizedBox(height: 8),
            _buildConstructorArgsForm(),
            const SizedBox(height: 20),
          ],

          // Step 4: Deploy
          if (!(_deploymentResult?['success'] == true)) ...[
            _buildSectionHeader(
              _constructorInputs.isNotEmpty ? 'Step 4: Deploy' : 'Step 3: Deploy',
            ),
            const SizedBox(height: 8),
            _buildDeployButton(hasCompilation),
          ],

          // Results
          if (_deploymentResult != null) ...[
            const SizedBox(height: 20),
            _buildDeploymentResults(),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title.toUpperCase(),
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.5),
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
      ),
    );
  }

  // ─── Wallet Connector (mirrors web WalletConnector.tsx) ───
  Widget _buildWalletConnector() {
    // If connected, show connected state
    if (_isWalletConnected && _walletAddress != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.neonGreen.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(LucideIcons.wallet, color: AppTheme.neonGreen, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _walletAddress!,
                    style: const TextStyle(
                      color: AppTheme.neonGreen,
                      fontFamily: 'monospace',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _selectedNetwork.toUpperCase(),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(LucideIcons.checkCircle, color: AppTheme.neonGreen, size: 16),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _disconnectWallet,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(LucideIcons.logOut, color: Colors.red, size: 14),
              ),
            ),
          ],
        ),
      );
    }

    // Not connected — show network selector + connect button
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Error banner
          if (_walletError != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.alertCircle, color: Colors.red, size: 14),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _walletError!,
                      style: TextStyle(color: Colors.red.withValues(alpha: 0.9), fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Network selector
          Text(
            'HEDERA NETWORK:',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.2)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedNetwork,
                isExpanded: true,
                dropdownColor: const Color(0xFF1A1A2E),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                icon: const Icon(LucideIcons.chevronDown, color: AppTheme.neonGreen, size: 16),
                items: _networks.map((net) {
                  return DropdownMenuItem(
                    value: net,
                    child: Row(
                      children: [
                        if (net == _selectedNetwork)
                          const Icon(LucideIcons.check, color: AppTheme.neonGreen, size: 14)
                        else
                          const SizedBox(width: 14),
                        const SizedBox(width: 8),
                        Text(
                          net[0].toUpperCase() + net.substring(1),
                          style: TextStyle(
                            color: net == _selectedNetwork ? AppTheme.neonGreen : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: _isConnecting
                    ? null
                    : (val) {
                        if (val != null) setState(() => _selectedNetwork = val);
                      },
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Connect button
          SizedBox(
            width: double.infinity,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isConnecting ? null : _connectWallet,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: _isConnecting
                        ? LinearGradient(colors: [Colors.grey.shade700, Colors.grey.shade600])
                        : const LinearGradient(colors: [AppTheme.neonGreen, AppTheme.neonCyan]),
                    boxShadow: !_isConnecting
                        ? [BoxShadow(color: AppTheme.neonGreen.withValues(alpha: 0.2), blurRadius: 12)]
                        : [],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isConnecting) ...[
                        const SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        ),
                        const SizedBox(width: 10),
                        const Text('Connecting...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      ] else ...[
                        const Icon(LucideIcons.wallet, color: Colors.white, size: 16),
                        const SizedBox(width: 10),
                        const Text('Connect HashPack Wallet', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Hint text
          Text(
            '💡 Connect your Hedera wallet to deploy. Get HashPack or Blade at hashpack.app',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            '👉 A QR code will appear to connect your wallet via your phone',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildContractSummary(bool hasCompilation) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          _summaryRow('Contract', widget.contractName),
          const SizedBox(height: 6),
          _summaryRow('Code Size', '${(widget.code.length / 1024).toStringAsFixed(2)} KB'),
          const SizedBox(height: 6),
          _summaryRow('Network', 'Hedera ${_selectedNetwork[0].toUpperCase()}${_selectedNetwork.substring(1)}'),
          const SizedBox(height: 6),
          _summaryRow('ABI', hasCompilation ? '✅ Available' : '❌ Missing'),
          const SizedBox(height: 6),
          _summaryRow('Bytecode', hasCompilation ? '✅ Available' : '❌ Missing'),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13)),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(
              color: AppTheme.neonGreen,
              fontWeight: FontWeight.w600,
              fontSize: 13,
              fontFamily: 'monospace',
            ),
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildCodeToggle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() => _showCode = !_showCode),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.neonGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _showCode ? LucideIcons.chevronDown : LucideIcons.chevronRight,
                  color: AppTheme.neonGreen,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  _showCode ? 'Hide Code' : 'Show Code',
                  style: const TextStyle(
                    color: AppTheme.neonGreen,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_showCode) ...[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.15)),
            ),
            child: Stack(
              children: [
                SingleChildScrollView(
                  child: Text(
                    widget.code,
                    style: const TextStyle(
                      color: AppTheme.neonGreen,
                      fontSize: 11,
                      fontFamily: 'monospace',
                      height: 1.4,
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: widget.code));
                      _showSnackBar('Code copied to clipboard');
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.neonGreen.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(LucideIcons.copy, color: AppTheme.neonGreen, size: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildConstructorArgsForm() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This contract requires constructor parameters:',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12),
          ),
          const SizedBox(height: 10),
          ..._constructorInputs.map((inp) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      inp.name,
                      style: const TextStyle(
                        color: AppTheme.neonGreen,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'monospace',
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        inp.type,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.4),
                          fontSize: 11,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: _argControllers[inp.name],
                  enabled: !_isDeploying,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'monospace',
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter ${inp.name} (${inp.type})',
                    hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.2)),
                    filled: true,
                    fillColor: Colors.black.withValues(alpha: 0.3),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: AppTheme.neonGreen.withValues(alpha: 0.2)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: AppTheme.neonGreen.withValues(alpha: 0.2)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: AppTheme.neonGreen.withValues(alpha: 0.5)),
                    ),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildDeployButton(bool hasCompilation) {
    final canDeploy = hasCompilation && !_isDeploying && _isWalletConnected;
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: canDeploy
                  ? const LinearGradient(colors: [AppTheme.neonGreen, AppTheme.neonCyan])
                  : LinearGradient(colors: [Colors.grey.shade700, Colors.grey.shade600]),
              boxShadow: canDeploy
                  ? [BoxShadow(color: AppTheme.neonGreen.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 4))]
                  : [],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: canDeploy ? _handleDeploy : null,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isDeploying) ...[
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Deploying to Hedera...',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ] else ...[
                        const Icon(LucideIcons.rocket, color: Colors.white, size: 18),
                        const SizedBox(width: 10),
                        Text(
                          'Deploy to Hedera ${_selectedNetwork[0].toUpperCase()}${_selectedNetwork.substring(1)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (!_isWalletConnected) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.alertCircle, color: Colors.orange.withValues(alpha: 0.7), size: 14),
              const SizedBox(width: 6),
              Text(
                'Connect your wallet to deploy',
                style: TextStyle(color: Colors.orange.withValues(alpha: 0.7), fontSize: 12),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildDeploymentResults() {
    final success = _deploymentResult?['success'] == true;
    final address = _deploymentResult?['contractAddress'] as String?;
    final txHash = _deploymentResult?['transactionHash'] as String?;
    final explorerUrl = _deploymentResult?['explorerUrl'] as String?;
    final error = _deploymentResult?['error'] as String?;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: success
            ? AppTheme.neonGreen.withValues(alpha: 0.08)
            : Colors.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: success
              ? AppTheme.neonGreen.withValues(alpha: 0.3)
              : Colors.red.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                success ? LucideIcons.checkCircle : LucideIcons.alertCircle,
                color: success ? AppTheme.neonGreen : Colors.red,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                success ? '✅ Deployment Successful!' : '❌ Deployment Failed',
                style: TextStyle(
                  color: success ? AppTheme.neonGreen : Colors.red,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (success && address != null) ...[
            _resultRow('Contract Address', address, copyable: true),
            const SizedBox(height: 8),
            if (txHash != null) _resultRow('Tx Hash', txHash),
            const SizedBox(height: 10),
            if (explorerUrl != null)
              GestureDetector(
                onTap: () async {
                  final uri = Uri.parse(explorerUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.neonGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.externalLink, color: AppTheme.neonGreen, size: 14),
                      SizedBox(width: 6),
                      Text(
                        'View on HashScan →',
                        style: TextStyle(
                          color: AppTheme.neonGreen,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ] else if (error != null) ...[
            Text(
              error,
              style: TextStyle(color: Colors.red.withValues(alpha: 0.9), fontSize: 13),
            ),
          ],
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => setState(() => _deploymentResult = null),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: const Text(
                'Try Again',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _resultRow(String label, String value, {bool copyable = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppTheme.neonGreen,
              fontSize: 12,
              fontFamily: 'monospace',
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
        if (copyable)
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: value));
              _showSnackBar('Address copied');
            },
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Icon(LucideIcons.copy, color: AppTheme.neonGreen.withValues(alpha: 0.6), size: 14),
            ),
          ),
      ],
    );
  }
}

/// Helper widget that opens the WebView wallet connection screen
/// and triggers a callback when a wallet is connected.
class _WalletWebViewScreenForDeploy extends StatelessWidget {
  final void Function(String accountId) onWalletConnected;

  const _WalletWebViewScreenForDeploy({required this.onWalletConnected});

  @override
  Widget build(BuildContext context) {
    // Import and use the existing WalletWebViewScreen
    return _WebViewWalletPage(onWalletConnected: onWalletConnected);
  }
}

class _WebViewWalletPage extends StatefulWidget {
  final void Function(String accountId) onWalletConnected;

  const _WebViewWalletPage({required this.onWalletConnected});

  @override
  State<_WebViewWalletPage> createState() => _WebViewWalletPageState();
}

class _WebViewWalletPageState extends State<_WebViewWalletPage> {
  final WalletWebViewService _walletService = WalletWebViewService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      appBar: AppBar(
        title: const Text('Connect Wallet', style: TextStyle(color: Colors.white)),
        backgroundColor: AppTheme.bgPrimary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.wallet, color: AppTheme.neonGreen, size: 48),
              const SizedBox(height: 24),
              const Text(
                'Connect your HashPack wallet\nvia the Dashboard first',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Go to Dashboard → Link Wallet to connect your Hedera wallet, then return here to deploy.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13),
              ),
              const SizedBox(height: 32),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(false),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(colors: [AppTheme.neonGreen, AppTheme.neonCyan]),
                    ),
                    child: const Text(
                      'Go Back',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

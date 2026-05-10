import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/widgets/animated_background.dart';
import 'package:promptchain_mobile/services/api_service.dart';
import 'package:promptchain_mobile/models/nft_model.dart';
import 'package:promptchain_mobile/viewmodels/auth_viewmodel.dart';
import 'package:promptchain_mobile/screens/wallet/wallet_webview_screen.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class NFTDetailScreen extends StatefulWidget {
  final GeneratedNFT nft;

  const NFTDetailScreen({super.key, required this.nft});

  @override
  State<NFTDetailScreen> createState() => _NFTDetailScreenState();
}

class _NFTDetailScreenState extends State<NFTDetailScreen> {
  late GeneratedNFT _nft;
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  int _userCredits = 0;

  // Controllers for metadata editing
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _nft = widget.nft;
    _nameController.text = _nft.metadata?.name ?? '';
    _descriptionController.text = _nft.metadata?.description ?? '';
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      final balance = await _apiService.getMyPctBalance();
      if (mounted) {
        setState(() {
          _userCredits = balance;
        });
      }
    } catch (e) {
      // Silently fail
    }
  }

  Future<bool> _ensureWalletConnected() async {
    final authVM = context.read<AuthViewModel>();

    if (authVM.user?.walletAddress != null) {
      return true;
    }

    // Open WebView wallet connection
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => const WalletWebViewScreen(),
      ),
    );

    if (!mounted) {
      return false;
    }

    if (result == true) {
      // Refresh user data after wallet linking
      await authVM.checkAuthStatus();
      if (authVM.user?.walletAddress != null) {
        return true;
      }
    }

    _showErrorDialog('Please connect your Hedera wallet first.');
    return false;
  }

  Future<void> _refreshNFT() async {
    try {
      final updatedNft = await _apiService.getNFTById(_nft.id);
      setState(() {
        _nft = updatedNft;
        _nameController.text = _nft.metadata?.name ?? '';
        _descriptionController.text = _nft.metadata?.description ?? '';
      });
    } catch (e) {
      // Silently fail
    }
  }

  Future<void> _saveMetadata() async {
    setState(() => _isLoading = true);
    try {
      await _apiService.updateNFTMetadata(
        _nft.id,
        name: _nameController.text.isNotEmpty ? _nameController.text : null,
        description: _descriptionController.text.isNotEmpty ? _descriptionController.text : null,
      );
      await _refreshNFT();
      setState(() => _isEditing = false);
      if (mounted) {
        _showInfoDialog('Metadata updated successfully!');
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog('Failed to update metadata: $e');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showResultDialog({required String title, required String message, IconData? icon, Color? color, String? url}) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: (color ?? AppTheme.neonCyan).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon ?? LucideIcons.checkCircle, color: color ?? AppTheme.neonCyan, size: 40),
              ),
              const SizedBox(height: 16),
              Text(title, style: GoogleFonts.spaceGrotesk(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(message, style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 14), textAlign: TextAlign.center),
              const SizedBox(height: 24),
              if (url != null)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () { Navigator.pop(ctx); _openUrl(url); },
                    icon: const Icon(LucideIcons.externalLink, size: 16),
                    label: Text('View on Explorer', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color ?? AppTheme.neonCyan,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              if (url != null) const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Close', style: GoogleFonts.inter(color: AppTheme.textSecondary)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showErrorDialog(String message) {
    final cleaned = message.replaceAll(RegExp(r'^Exception:\s*'), '');
    _showResultDialog(
      title: 'Minting Failed',
      message: cleaned,
      icon: LucideIcons.alertCircle,
      color: Colors.redAccent,
    );
  }

  void _showInfoDialog(String message) {
    _showResultDialog(
      title: 'Success',
      message: message,
      icon: LucideIcons.checkCircle,
      color: AppTheme.neonCyan,
    );
  }

  Future<void> _mintOnHedera() async {
    if (!await _ensureWalletConnected()) return;

    const cost = 2;
    if (_userCredits < cost) {
      _showErrorDialog('Insufficient PCTT. Need $cost PCTT to mint.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await _apiService.mintNFTHedera(_nft.id);
      if (result.success) {
        await _refreshNFT();
        await _loadUserData();
        if (mounted) {
          _showResultDialog(
            title: 'Minted on Hedera!',
            message: 'Serial #${result.serialNumber}',
            icon: LucideIcons.hexagon,
            color: AppTheme.neonGreen,
            url: result.hashscanUrl,
          );
        }
      } else {
        throw Exception(result.error ?? 'Minting failed');
      }
    } catch (e) {
      await _refreshNFT();
      if (mounted) _showErrorDialog('$e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _mintOnEvm() async {
    if (!await _ensureWalletConnected()) return;

    const cost = 50;
    if (_userCredits < cost) {
      _showErrorDialog('Insufficient PCTT. Need $cost PCTT to mint.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await _apiService.mintNFTEvm(_nft.id);
      if (result.success) {
        await _refreshNFT();
        await _loadUserData();
        if (mounted) {
          _showResultDialog(
            title: 'Minted on EVM!',
            message: 'Transaction confirmed on-chain.',
            icon: LucideIcons.wallet,
            color: Colors.blue,
            url: result.explorerUrl,
          );
        }
      } else {
        throw Exception(result.error ?? 'Minting failed');
      }
    } catch (e) {
      await _refreshNFT();
      if (mounted) _showErrorDialog('$e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _mintOnSolana() async {
    if (!await _ensureWalletConnected()) return;

    const cost = 1;
    if (_userCredits < cost) {
      _showErrorDialog('Insufficient PCTT. Need $cost PCTT to mint.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await _apiService.mintNFTSolana(_nft.id);
      if (result.success) {
        await _refreshNFT();
        await _loadUserData();
        if (mounted) {
          _showResultDialog(
            title: 'Minted on Solana!',
            message: 'Transaction confirmed on-chain.',
            icon: LucideIcons.zap,
            color: AppTheme.neonPurple,
            url: result.explorerUrl,
          );
        }
      } else {
        throw Exception(result.error ?? 'Minting failed');
      }
    } catch (e) {
      await _refreshNFT();
      if (mounted) _showErrorDialog('$e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _downloadImage() async {
    // Implement download functionality
    _showInfoDialog('Download started...');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.pop(context, true),
        ),
        actions: [
          // PCTT Balance
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.cardSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppTheme.neonGreen,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$_userCredits PCTT',
                  style: GoogleFonts.jetBrainsMono(
                    color: AppTheme.neonGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const AnimatedBackground(),
          _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppTheme.neonCyan),
                )
              : CustomScrollView(
                  slivers: [
                    // NFT Image
                    SliverToBoxAdapter(
                      child: Hero(
                        tag: 'nft-${_nft.id}',
                        child: Container(
                          height: MediaQuery.of(context).size.height * 0.4,
                          margin: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: _nft.isDeployed
                                    ? AppTheme.neonGreen.withOpacity(0.3)
                                    : AppTheme.neonCyan.withOpacity(0.2),
                                blurRadius: 30,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.network(
                                  _resolveImageUrl(_nft.imageUrl),
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    color: AppTheme.cardSurface,
                                    child: Icon(
                                      LucideIcons.image,
                                      size: 64,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                                // Gradient overlay
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    height: 100,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Colors.black.withOpacity(0.9),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                // Chain badges
                                Positioned(
                                  top: 16,
                                  right: 16,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      if (_nft.isDeployed)
                                        _buildChainBadge('HEDERA', AppTheme.neonGreen, LucideIcons.hexagon),
                                      if (_nft.web3Minted)
                                        _buildChainBadge('EVM', Colors.blue, LucideIcons.wallet),
                                      if (_nft.solanaMinted)
                                        _buildChainBadge('SOLANA', AppTheme.neonPurple, LucideIcons.zap),
                                      if (!_nft.isMinted)
                                        _buildChainBadge('DRAFT', AppTheme.textSecondary, LucideIcons.file),
                                    ],
                                  ),
                                ),
                                // Action buttons
                                Positioned(
                                  bottom: 16,
                                  right: 16,
                                  child: Row(
                                    children: [
                                      _buildActionButton(
                                        LucideIcons.download,
                                        'Download',
                                        _downloadImage,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Content
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Title & Edit Toggle
                            Row(
                              children: [
                                Expanded(
                                  child: _isEditing
                                      ? TextField(
                                          controller: _nameController,
                                          style: GoogleFonts.spaceGrotesk(
                                            color: Colors.white,
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: 'NFT Name',
                                            hintStyle: TextStyle(
                                              color: AppTheme.textTertiary,
                                            ),
                                            border: InputBorder.none,
                                          ),
                                        )
                                      : Text(
                                          _nft.metadata?.name ?? 'Untitled NFT',
                                          style: GoogleFonts.spaceGrotesk(
                                            color: Colors.white,
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    if (_isEditing) {
                                      _saveMetadata();
                                    } else {
                                      setState(() => _isEditing = true);
                                    }
                                  },
                                  icon: Icon(
                                    _isEditing ? LucideIcons.check : LucideIcons.edit3,
                                    color: AppTheme.neonCyan,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Prompt
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppTheme.cardSurface.withOpacity(0.5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.glassBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'PROMPT',
                                    style: GoogleFonts.jetBrainsMono(
                                      color: AppTheme.textTertiary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _nft.prompt,
                                    style: GoogleFonts.inter(
                                      color: AppTheme.textSecondary,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Description (if editing)
                            if (_isEditing) ...[
                              TextField(
                                controller: _descriptionController,
                                maxLines: 3,
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'Description',
                                  labelStyle: TextStyle(color: AppTheme.textTertiary),
                                  hintText: 'Add a description...',
                                  hintStyle: TextStyle(color: AppTheme.textTertiary.withOpacity(0.5)),
                                  filled: true,
                                  fillColor: AppTheme.cardSurface.withOpacity(0.5),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: AppTheme.glassBorder),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: AppTheme.neonCyan),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                            ] else if (_nft.metadata?.description != null) ...[
                              Text(
                                _nft.metadata!.description!,
                                style: GoogleFonts.inter(
                                  color: AppTheme.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Metadata Grid
                            _buildInfoGrid(),
                            const SizedBox(height: 24),

                            // Minting Section
                            Text(
                              'MINT ON BLOCKCHAIN',
                              style: GoogleFonts.jetBrainsMono(
                                color: AppTheme.textTertiary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Hedera
                            if (_nft.isDeployed && _nft.hashscanUrl != null)
                              _buildExplorerLink('View on HashScan', _nft.hashscanUrl!, AppTheme.neonGreen)
                            else
                              _buildMintButton(
                                'Mint on Hedera',
                                '2 PCTT',
                                AppTheme.neonGreen,
                                LucideIcons.hexagon,
                                _mintOnHedera,
                              ),
                            const SizedBox(height: 8),
                            // EVM
                            if (_nft.web3Minted && _nft.web3TxHash != null)
                              _buildExplorerLink('View on EVM Explorer', 'https://sepolia.etherscan.io/tx/${_nft.web3TxHash}', Colors.blue)
                            else
                              _buildMintButton(
                                'Mint on EVM',
                                '50 PCTT',
                                Colors.blue,
                                LucideIcons.wallet,
                                _mintOnEvm,
                              ),
                            const SizedBox(height: 8),
                            // Solana
                            if (_nft.solanaMinted && _nft.solanaTxHash != null)
                              _buildExplorerLink('View on Solana Explorer', 'https://explorer.solana.com/tx/${_nft.solanaTxHash}?cluster=devnet', AppTheme.neonPurple)
                            else
                              _buildMintButton(
                                'Mint on Solana',
                                '1 PCTT',
                                AppTheme.neonPurple,
                                LucideIcons.zap,
                                _mintOnSolana,
                              ),
                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _buildChainBadge(String label, Color color, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.jetBrainsMono(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _buildInfoGrid() {
    final items = [
      {'label': 'CREATED', 'value': _formatDate(_nft.createdAt)},
      {'label': 'MODEL', 'value': _nft.modelId},
      {'label': 'SUPPLY', 'value': '${_nft.metadata?.supply ?? 1}'},
      if (_nft.hederaTokenId != null)
        {'label': 'TOKEN ID', 'value': _nft.hederaTokenId!},
      if (_nft.hederaSerialNumber != null)
        {'label': 'SERIAL #', 'value': '${_nft.hederaSerialNumber!}'},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 2,
          childAspectRatio: MediaQuery.of(context).size.width > 400 ? 2.8 : 2.2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 12,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item['label']!,
                style: GoogleFonts.jetBrainsMono(
                  color: AppTheme.textTertiary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item['value']!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMintButton(String label, String cost, Color color, IconData icon, VoidCallback? onTap) {
    final isDisabled = onTap == null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isDisabled ? AppTheme.cardSurface.withOpacity(0.3) : color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDisabled ? AppTheme.glassBorder : color.withOpacity(0.5),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isDisabled ? AppTheme.textSecondary : color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  color: isDisabled ? AppTheme.textSecondary : Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isDisabled ? Colors.transparent : color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDisabled ? Colors.transparent : color.withOpacity(0.3),
                ),
              ),
              child: Text(
                cost,
                style: GoogleFonts.jetBrainsMono(
                  color: isDisabled ? AppTheme.textTertiary : color,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExplorerLink(String label, String url, Color color) {
    return GestureDetector(
      onTap: () => _openUrl(url),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(LucideIcons.externalLink, color: color, size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(LucideIcons.arrowUpRight, color: color, size: 16),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _resolveImageUrl(String url) {
    if (url.startsWith('http://localhost:3001/api')) {
      return url.replaceFirst('http://localhost:3001/api', ApiService().baseUrl);
    }
    if (url.startsWith('http://localhost:3001')) {
      return url.replaceFirst('http://localhost:3001', ApiService().baseUrl.replaceAll('/api', ''));
    }
    return url;
  }
}

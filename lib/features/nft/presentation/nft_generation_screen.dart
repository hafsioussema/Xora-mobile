
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/widgets/glass_card.dart';
import 'package:promptchain_mobile/widgets/animated_background.dart';
import 'package:promptchain_mobile/services/api_service.dart';

class NftGenerationScreen extends StatefulWidget {
  const NftGenerationScreen({super.key});

  @override
  State<NftGenerationScreen> createState() => _NftGenerationScreenState();
}

class _NftModel {
  final String label;
  final String provider;
  final String id;
  const _NftModel(this.label, this.provider, this.id);
}

const List<_NftModel> _availableModels = [
  _NftModel('Pollinations Flux (Free)', 'free', 'pollinations/flux'),
  _NftModel('Gemini 2.5 Flash', 'gemini', 'gemini-2.5-flash-image'),
  _NftModel('Dall-E 3', 'openai', 'dall-e-3'),
  _NftModel('Fal.ai Flux', 'fal', 'fal-ai/flux/schnell'),
];

class _NftStyle {
  final String id;
  final String label;
  const _NftStyle(this.id, this.label);
}

const List<_NftStyle> _availableStyles = [
  _NftStyle('none', 'None'),
  _NftStyle('detailed', 'Detailed Textures'),
  _NftStyle('hdr', 'Enhance (HDR)'),
  _NftStyle('3d', '3D Model'),
  _NftStyle('cinematic', 'Cinematic'),
  _NftStyle('anime', 'Retro Anime'),
];

class _NftGenerationScreenState extends State<NftGenerationScreen> {
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _apiKeyController = TextEditingController();
  
  int _supply = 1;
  _NftModel _selectedModel = _availableModels[0];
  _NftStyle _selectedStyle = _availableStyles[0];
  bool _isGenerating = false;

  @override
  void dispose() {
    _promptController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.zap, color: AppTheme.neonCyan, size: 20),
              const SizedBox(width: 8),
              RichText(
                text: TextSpan(
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  children: const [
                    TextSpan(text: 'Prompt', style: TextStyle(color: Colors.white)),
                    TextSpan(text: 'Chain', style: TextStyle(color: AppTheme.neonCyan)),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppTheme.neonGreen,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'CREDITS: 0',
                  style: GoogleFonts.jetBrainsMono(
                    color: Colors.white,
                    fontSize: 12,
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
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 20),
            // Floating Images (Placeholders)
            SizedBox(
              height: 200,
              child: Stack(
                children: [
                  Positioned(
                    left: 20,
                    top: 0,
                    child: Transform.rotate(
                      angle: -0.2,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: AppTheme.neonCyan.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.neonCyan.withOpacity(0.3)),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.neonCyan.withOpacity(0.2),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            'assets/images/nft_mobile.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 20,
                    bottom: 0,
                    child: Transform.rotate(
                      angle: 0.1,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: AppTheme.neonPurple.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.neonPurple.withOpacity(0.3)),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.neonPurple.withOpacity(0.2),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            'assets/images/nft_mobile2.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // Title
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
                children: [
                  const TextSpan(text: 'Generate '),
                  TextSpan(
                    text: 'NFTs',
                    style: TextStyle(
                      color: AppTheme.neonCyan,
                      shadows: [
                        BoxShadow(
                          color: AppTheme.neonCyan.withOpacity(0.5),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                  ),
                  const TextSpan(text: ' with\nAI.'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Create and deploy NFT artwork in seconds',
              style: GoogleFonts.inter(
                color: AppTheme.textSecondary,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 40),

            // Prompt Input Area
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cardSurface.withOpacity(0.5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.glassBorder),
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _promptController,
                    maxLines: 4,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'A collection of cute cyberpunk robots',
                      hintStyle: TextStyle(color: AppTheme.textTertiary.withOpacity(0.5)),
                      border: InputBorder.none,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          _buildPromptAction(LucideIcons.sparkles, 'New'),
                          const SizedBox(width: 8),
                          _buildPromptAction(LucideIcons.wand2, null),
                          const SizedBox(width: 8),
                          _buildPromptAction(LucideIcons.image, null),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          if (_promptController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter a prompt')),
                            );
                            return;
                          }
                          
                          if (_selectedModel.provider != 'free' && _apiKeyController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Please enter your ${_selectedModel.provider.toUpperCase()} API key')),
                            );
                            return;
                          }

                          // Check PCT balance first
                          final cost = _supply > 1 ? 10 * _supply : 10;
                          try {
                            final balance = await ApiService().getMyPctBalance();
                            if (balance < cost) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Insufficient PCT balance. Need $cost PCT, have $balance PCT.')),
                                );
                              }
                              return;
                            }
                          } catch (e) {
                            // Continue even if balance check fails
                          }

                          setState(() => _isGenerating = true);
                          
                          try {
                            final result = await ApiService().generateNFT(
                              prompt: _promptController.text.trim(),
                              type: _supply > 1 ? 'collection' : 'single',
                              modelId: _selectedModel.id,
                              provider: _selectedModel.provider,
                              apiKey: _selectedModel.provider != 'free' ? _apiKeyController.text.trim() : null,
                              style: _selectedStyle.id,
                            );
                            
                            // Handle job polling if jobIds are returned
                            final jobIds = result['jobIds'] as List<dynamic>?;
                            if (jobIds != null && jobIds.isNotEmpty) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Queued ${jobIds.length} NFT(s) for generation. Polling for results...')),
                                );
                              }
                              
                              // Start polling for job results
                              await for (final nft in ApiService().pollNFTJobs(jobIds.cast<String>())) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('NFT "${nft.metadata?.name ?? nft.prompt.substring(0, 20)}" generated!')),
                                  );
                                }
                              }
                            } else {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('NFT Generation queued successfully!')),
                                );
                              }
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: ${e.toString()}')),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _isGenerating = false);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.neonCyan,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          _isGenerating ? 'GENERATING...' : 'GENERATE (${_supply > 1 ? 10 * _supply : 10} PCT)',
                          style: GoogleFonts.jetBrainsMono(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Options Grid
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.5,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.cardSurface.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.glassBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'SUPPLY',
                        style: GoogleFonts.jetBrainsMono(
                          color: AppTheme.textTertiary,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          InkWell(
                            onTap: () => setState(() => _supply = (_supply > 1) ? _supply - 1 : 1),
                            child: const Padding(
                              padding: EdgeInsets.all(4.0),
                              child: Icon(LucideIcons.minus, size: 16, color: Colors.white),
                            ),
                          ),
                          Text(
                            _supply.toString(),
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          InkWell(
                            onTap: () => setState(() => _supply = (_supply < 10000) ? _supply + 1 : 10000),
                            child: const Padding(
                              padding: EdgeInsets.all(4.0),
                              child: Icon(LucideIcons.plus, size: 16, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _buildOptionDropdown(
                  'MODEL', 
                  _selectedModel.label, 
                  Icons.keyboard_arrow_down,
                  onTap: _showModelSelectionSheet,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_selectedModel.provider != 'free') ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardSurface.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.glassBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(LucideIcons.key, size: 16, color: AppTheme.neonCyan),
                        const SizedBox(width: 8),
                        Text(
                          'YOUR API KEY (BYOK)',
                          style: GoogleFonts.jetBrainsMono(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _apiKeyController,
                      obscureText: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.black.withOpacity(0.2),
                        hintText: 'Enter your ${_selectedModel.provider.toUpperCase()} API key...',
                        hintStyle: TextStyle(color: AppTheme.textTertiary.withOpacity(0.5), fontSize: 13),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: AppTheme.neonCyan),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(child: _buildOptionButton('STYLE: ${_selectedStyle.label}', _selectedStyle.id == 'none' ? LucideIcons.plus : LucideIcons.check, onTap: _showStyleSelectionSheet)),
                const SizedBox(width: 12),
                Expanded(child: _buildOptionButton('2 STEPS', LucideIcons.plus)),
              ],
            ),
            const SizedBox(height: 40),

            // Freemium Plan Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E2E), // Darker background
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.cardSurface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(LucideIcons.user, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current cost of generation is free.',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'Wish to gain access to more features?',
                          style: GoogleFonts.inter(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'FREEMIUM\nPLAN',
                        textAlign: TextAlign.right,
                        style: GoogleFonts.jetBrainsMono(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.neonCyan,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(LucideIcons.arrowRight, size: 16, color: Colors.black),
                  ),
                ],
              ),
            ),
             const SizedBox(height: 40),
          ],
        ),
      ),
        ],
      ),
    );
  }

  Widget _buildPromptAction(IconData icon, String? label) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: label != null ? 12 : 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.textSecondary),
          if (label != null) ...[
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.inter(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showModelSelectionSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bgSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Model',
              style: GoogleFonts.spaceGrotesk(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ..._availableModels.map((model) => InkWell(
              onTap: () {
                setState(() => _selectedModel = model);
                Navigator.pop(context);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.1))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      model.label,
                      style: GoogleFonts.inter(
                        color: model.id == _selectedModel.id ? AppTheme.neonCyan : Colors.white,
                        fontSize: 16,
                        fontWeight: model.id == _selectedModel.id ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    if (model.id == _selectedModel.id)
                      const Icon(LucideIcons.check, color: AppTheme.neonCyan, size: 20),
                  ],
                ),
              ),
            )),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showStyleSelectionSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bgSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select A Style',
              style: GoogleFonts.spaceGrotesk(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ..._availableStyles.map((style) => InkWell(
              onTap: () {
                setState(() => _selectedStyle = style);
                Navigator.pop(context);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.1))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      style.label,
                      style: GoogleFonts.inter(
                        color: style.id == _selectedStyle.id ? AppTheme.neonCyan : Colors.white,
                        fontSize: 16,
                        fontWeight: style.id == _selectedStyle.id ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    if (style.id == _selectedStyle.id)
                      const Icon(LucideIcons.check, color: AppTheme.neonCyan, size: 20),
                  ],
                ),
              ),
            )),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionDropdown(String label, String value, IconData trailingIcon, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.cardSurface.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.glassBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.jetBrainsMono(
                      color: AppTheme.textTertiary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(trailingIcon, color: AppTheme.textSecondary, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionButton(String label, IconData icon, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.cardSurface.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.glassBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.jetBrainsMono(
                  color: Colors.white,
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
}

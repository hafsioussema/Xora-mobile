import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/widgets/animated_background.dart';
import 'package:promptchain_mobile/services/api_service.dart';

class _ChatMessage {
  final String id;
  final String role;
  final String text;
  final DateTime timestamp;
  final String? imageUrl;
  final String? nftId;

  _ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.imageUrl,
    this.nftId,
  });
}

class _NftModel {
  final String label;
  final String provider;
  final String id;
  const _NftModel(this.label, this.provider, this.id);
}

const List<_NftModel> _availableModels = [
  _NftModel('Pollinations Flux', 'free', 'flux'),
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
  _NftStyle('3d-model', '3D Model'),
  _NftStyle('cinematic', 'Cinematic'),
  _NftStyle('anime', 'Retro Anime'),
];

class NftGenerationScreen extends StatefulWidget {
  const NftGenerationScreen({super.key});

  @override
  State<NftGenerationScreen> createState() => _NftGenerationScreenState();
}

class _NftGenerationScreenState extends State<NftGenerationScreen> {
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _apiKeyController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  final List<_ChatMessage> _messageHistory = [];
  int _supply = 1;
  _NftModel _selectedModel = _availableModels[0];
  _NftStyle _selectedStyle = _availableStyles[0];
  bool _isGenerating = false;
  int _pctBalance = 0;

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  Future<void> _loadBalance() async {
    try {
      final balance = await ApiService().getMyPctBalance();
      if (mounted) setState(() => _pctBalance = balance);
    } catch (_) {}
  }

  @override
  void dispose() {
    _promptController.dispose();
    _apiKeyController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }

  Future<void> _handleGenerate() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) return;
    
    if (_selectedModel.provider != 'free' && _apiKeyController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter your ${_selectedModel.provider.toUpperCase()} API key in settings')),
      );
      return;
    }

    setState(() {
      _messageHistory.add(_ChatMessage(
        id: 'user-${DateTime.now().millisecondsSinceEpoch}',
        role: 'user',
        text: prompt,
        timestamp: DateTime.now(),
      ));
      _isGenerating = true;
    });
    
    _promptController.clear();
    _scrollToBottom();

    try {
      final result = await ApiService().generateNFT(
        prompt: prompt,
        supply: _supply,
        singleImage: _supply == 1,
        modelId: _selectedModel.id,
        provider: _selectedModel.provider,
        apiKey: _selectedModel.provider != 'free' ? _apiKeyController.text.trim() : null,
        style: _selectedStyle.label,
      );
      
      final jobIds = result['jobIds'] as List<dynamic>?;
      if (jobIds != null && jobIds.isNotEmpty) {
        await for (final nft in ApiService().pollNFTJobs(jobIds.cast<String>())) {
          if (mounted) {
            setState(() {
              _messageHistory.add(_ChatMessage(
                id: 'assistant-${DateTime.now().millisecondsSinceEpoch}',
                role: 'assistant',
                text: 'Here is an NFT I generated from "${nft.prompt}".',
                timestamp: DateTime.now(),
                imageUrl: nft.imageUrl,
                nftId: nft.id,
              ));
            });
            _loadBalance();
            _scrollToBottom();
          }
        }
      } else {
        // In case the API returns the result directly (single synchronous generation fallback)
        if (result['success'] == true && result['nft'] != null) {
          if (mounted) {
            setState(() {
              _messageHistory.add(_ChatMessage(
                id: 'assistant-${DateTime.now().millisecondsSinceEpoch}',
                role: 'assistant',
                text: 'Here is an NFT I generated from "$prompt".',
                timestamp: DateTime.now(),
                imageUrl: result['nft']['imageUrl'],
                nftId: result['nft']['id'],
              ));
            });
            _loadBalance();
            _scrollToBottom();
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
        _scrollToBottom();
      }
    }
  }

  void _showSettingsModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 20, right: 20, top: 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Generation Settings', style: GoogleFonts.spaceGrotesk(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                      IconButton(
                        icon: const Icon(LucideIcons.x, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      )
                    ],
                  ),
                  const SizedBox(height: 20),
                  
                  // Model
                  Text('MODEL', style: GoogleFonts.jetBrainsMono(fontSize: 12, color: AppTheme.textTertiary)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.glassBorder)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<_NftModel>(
                        value: _selectedModel,
                        isExpanded: true,
                        dropdownColor: AppTheme.bgSecondary,
                        icon: const Padding(padding: EdgeInsets.only(right: 12), child: Icon(Icons.keyboard_arrow_down, color: Colors.white)),
                        items: _availableModels.map((model) => DropdownMenuItem(
                          value: model,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Text(model.label, style: const TextStyle(color: Colors.white)),
                          ),
                        )).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => _selectedModel = val);
                            setState(() => _selectedModel = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // API Key if required
                  if (_selectedModel.provider != 'free') ...[
                    Text('API KEY', style: GoogleFonts.jetBrainsMono(fontSize: 12, color: AppTheme.textTertiary)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _apiKeyController,
                      style: const TextStyle(color: Colors.white),
                      obscureText: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppTheme.cardSurface,
                        hintText: 'Enter ${_selectedModel.provider.toUpperCase()} key...',
                        hintStyle: TextStyle(color: AppTheme.textTertiary.withOpacity(0.5)),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Style
                  Text('STYLE', style: GoogleFonts.jetBrainsMono(fontSize: 12, color: AppTheme.textTertiary)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.glassBorder)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<_NftStyle>(
                        value: _selectedStyle,
                        isExpanded: true,
                        dropdownColor: AppTheme.bgSecondary,
                        icon: const Padding(padding: EdgeInsets.only(right: 12), child: Icon(Icons.keyboard_arrow_down, color: Colors.white)),
                        items: _availableStyles.map((style) => DropdownMenuItem(
                          value: style,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Text(style.label, style: const TextStyle(color: Colors.white)),
                          ),
                        )).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => _selectedStyle = val);
                            setState(() => _selectedStyle = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Supply
                  Text('SUPPLY', style: GoogleFonts.jetBrainsMono(fontSize: 12, color: AppTheme.textTertiary)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(LucideIcons.minus, color: Colors.white),
                        onPressed: () {
                          if (_supply > 1) {
                            setModalState(() => _supply--);
                            setState(() => _supply--);
                          }
                        },
                      ),
                      Text('$_supply', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(LucideIcons.plus, color: Colors.white),
                        onPressed: () {
                          setModalState(() => _supply++);
                          setState(() => _supply++);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            const Icon(LucideIcons.bot, color: AppTheme.neonCyan, size: 24),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Neural Assistant', style: GoogleFonts.spaceGrotesk(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                Text('v2.4 Core', style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.textTertiary)),
              ],
            ),
          ],
        ),
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.neonGreen, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(
                    'PCTT: $_pctBalance',
                    style: GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const AnimatedBackground(),
          Column(
            children: [
              Expanded(
                child: _messageHistory.isEmpty && !_isGenerating
                    ? _buildEmptyState()
                    : _buildChatFeed(),
              ),
              _buildCommandPalette(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [AppTheme.neonCyan.withOpacity(0.2), AppTheme.neonPurple.withOpacity(0.2)]),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.neonCyan.withOpacity(0.2)),
              ),
              child: const Icon(LucideIcons.sparkles, color: AppTheme.neonCyan, size: 32),
            ),
            const SizedBox(height: 24),
            Text('Ready when you are.', style: GoogleFonts.spaceGrotesk(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 8),
            Text('Describe any image and I\'ll generate it as an NFT.', textAlign: TextAlign.center, style: GoogleFonts.inter(color: AppTheme.textSecondary)),
            const SizedBox(height: 32),
            Wrap(
              spacing: 8, runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                'Cyberpunk character', 'Abstract art', 'Pixel art dragon', 'Neon landscape'
              ].map((prompt) => GestureDetector(
                onTap: () {
                  _promptController.text = prompt;
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.cardSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.glassBorder),
                  ),
                  child: Text(prompt, style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 12)),
                ),
              )).toList(),
            ),
          ],
        ),
      ),
    );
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

  Widget _buildChatFeed() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      itemCount: _messageHistory.length + (_isGenerating ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _messageHistory.length && _isGenerating) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(color: AppTheme.neonCyan.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: const Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.neonCyan))),
                ),
                const SizedBox(width: 12),
                Text('Generating...', style: GoogleFonts.inter(color: AppTheme.textSecondary, fontStyle: FontStyle.italic)),
              ],
            ),
          );
        }

        final msg = _messageHistory[index];
        final isUser = msg.role == 'user';
        
        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!isUser) ...[
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(color: AppTheme.neonCyan.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(LucideIcons.bot, color: AppTheme.neonCyan, size: 16),
                ),
                const SizedBox(width: 12),
              ],
              
              Flexible(
                child: Column(
                  crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Text(
                      isUser ? 'You' : 'Neural Assistant',
                      style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.textTertiary, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isUser ? AppTheme.neonCyan.withOpacity(0.1) : AppTheme.cardSurface,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(16),
                          topRight: const Radius.circular(16),
                          bottomLeft: Radius.circular(isUser ? 16 : 4),
                          bottomRight: Radius.circular(isUser ? 4 : 16),
                        ),
                        border: Border.all(color: isUser ? AppTheme.neonCyan.withOpacity(0.2) : AppTheme.glassBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (msg.imageUrl != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(_resolveImageUrl(msg.imageUrl!), fit: BoxFit.cover),
                            ),
                            const SizedBox(height: 12),
                          ],
                          Text(msg.text, style: GoogleFonts.inter(color: Colors.white, fontSize: 14)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (isUser) ...[
                const SizedBox(width: 12),
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(LucideIcons.user, color: AppTheme.textSecondary, size: 16),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCommandPalette() {
    return Container(
      padding: const EdgeInsets.all(16).copyWith(bottom: MediaQuery.of(context).padding.bottom + 16),
      decoration: BoxDecoration(
        color: AppTheme.bgSecondary.withOpacity(0.9),
        border: Border(top: BorderSide(color: AppTheme.glassBorder)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            icon: const Icon(LucideIcons.settings, color: AppTheme.textSecondary),
            onPressed: _showSettingsModal,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.cardSurface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.glassBorder),
              ),
              child: TextField(
                controller: _promptController,
                style: const TextStyle(color: Colors.white),
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Describe an image...',
                  hintStyle: TextStyle(color: AppTheme.textTertiary),
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _handleGenerate(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: const BoxDecoration(
              color: AppTheme.neonCyan,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(LucideIcons.send, color: Colors.black, size: 18),
              onPressed: _isGenerating ? null : _handleGenerate,
            ),
          ),
        ],
      ),
    );
  }
}

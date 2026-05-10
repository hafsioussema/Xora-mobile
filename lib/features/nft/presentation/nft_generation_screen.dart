import 'dart:io';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/widgets/animated_background.dart';
import 'package:promptchain_mobile/services/api_service.dart';
import 'package:promptchain_mobile/models/nft_model.dart';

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

  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role,
    'text': text,
    'timestamp': timestamp.toIso8601String(),
    'imageUrl': imageUrl,
    'nftId': nftId,
  };

  factory _ChatMessage.fromJson(Map<String, dynamic> json) => _ChatMessage(
    id: json['id'] as String,
    role: json['role'] as String,
    text: json['text'] as String,
    timestamp: DateTime.parse(json['timestamp'] as String),
    imageUrl: json['imageUrl'] as String?,
    nftId: json['nftId'] as String?,
  );
}

class _ChatSession {
  final String id;
  final String title;
  final DateTime updatedAt;
  final List<_ChatMessage> messages;
  final List<GeneratedNFT> sessionNfts;

  _ChatSession({required this.id, required this.title, required this.updatedAt, required this.messages, required this.sessionNfts});

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'updatedAt': updatedAt.toIso8601String(),
    'messages': messages.map((m) => m.toJson()).toList(),
    'sessionNfts': sessionNfts.map((n) => n.toJson()).toList(),
  };

  factory _ChatSession.fromJson(Map<String, dynamic> json) => _ChatSession(
    id: json['id'] as String,
    title: json['title'] as String,
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    messages: (json['messages'] as List).map((e) => _ChatMessage.fromJson(e as Map<String, dynamic>)).toList(),
    sessionNfts: (json['sessionNfts'] as List).map((e) => GeneratedNFT.fromJson(e as Map<String, dynamic>)).toList(),
  );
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

  // Progress State
  bool _isGenModalOpen = false;
  int _genTotal = 0;
  int _genCompleted = 0;
  int _genFailed = 0;
  String _genStatus = ''; // 'generating', 'completed', 'failed'
  List<GeneratedNFT> _completedNfts = [];
  List<GeneratedNFT> _sessionNfts = [];

  // Fullscreen Viewer State
  String? _fullscreenImageUrl;

  // Reference Image State
  String? _referenceNftId;
  String? _referenceImageUrl;

  // History State
  List<_ChatSession> _allSessions = [];
  String? _currentSessionId;
  static const String _historyStorageKey = 'generatorHistory_v1';

  @override
  void initState() {
    super.initState();
    _loadBalance();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyStr = prefs.getString(_historyStorageKey);
      if (historyStr != null) {
        final List<dynamic> data = jsonDecode(historyStr);
        final sessions = data.map((e) => _ChatSession.fromJson(e as Map<String, dynamic>)).toList();
        if (mounted) {
          setState(() {
            _allSessions = sessions;
            if (sessions.isNotEmpty) {
              _loadSession(sessions.first.id);
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Failed to load history: $e');
    }
  }

  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = _allSessions.map((s) => s.toJson()).toList();
      await prefs.setString(_historyStorageKey, jsonEncode(data));
    } catch (e) {
      debugPrint('Failed to save history: $e');
    }
  }

  void _loadSession(String id) {
    final session = _allSessions.firstWhere((s) => s.id == id);
    setState(() {
      _currentSessionId = id;
      _messageHistory.clear();
      _messageHistory.addAll(session.messages);
      _sessionNfts.clear();
      _sessionNfts.addAll(session.sessionNfts);
    });
    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
  }

  void _startNewSession() {
    setState(() {
      _currentSessionId = null;
      _messageHistory.clear();
      _sessionNfts.clear();
    });
  }

  void _updateCurrentSession() {
    if (_currentSessionId == null) return;
    final index = _allSessions.indexWhere((s) => s.id == _currentSessionId);
    if (index != -1) {
      _allSessions[index] = _ChatSession(
        id: _allSessions[index].id,
        title: _allSessions[index].title,
        updatedAt: DateTime.now(),
        messages: _messageHistory.toList(),
        sessionNfts: _sessionNfts.toList(),
      );
      _saveHistory();
    }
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

  void _showPopup(String message, {bool isError = false}) {
    if (!mounted) return;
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
                  color: (isError ? Colors.redAccent : AppTheme.neonCyan).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isError ? LucideIcons.alertCircle : LucideIcons.checkCircle,
                  color: isError ? Colors.redAccent : AppTheme.neonCyan,
                  size: 40,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isError ? 'Error' : 'Success',
                style: GoogleFonts.spaceGrotesk(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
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

  Future<void> _handleGenerate() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) return;
    
    if (_selectedModel.provider != 'free' && _apiKeyController.text.trim().isEmpty) {
      _showPopup('Please enter your ${_selectedModel.provider.toUpperCase()} API key in settings', isError: true);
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

    if (_currentSessionId == null) {
      _currentSessionId = 'chat-${DateTime.now().millisecondsSinceEpoch}';
      _allSessions.insert(0, _ChatSession(
        id: _currentSessionId!,
        title: prompt,
        updatedAt: DateTime.now(),
        messages: _messageHistory.toList(),
        sessionNfts: _sessionNfts.toList(),
      ));
      _saveHistory();
    } else {
      _updateCurrentSession();
    }
    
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
        referenceImage: _referenceNftId != null ? 'nft://$_referenceNftId' : null,
      );
      
      final jobIds = result['jobIds'] as List<dynamic>?;
      if (jobIds != null && jobIds.isNotEmpty) {
        if (mounted) {
          setState(() {
            _isGenModalOpen = true;
            _genTotal = jobIds.length;
            _genCompleted = 0;
            _genFailed = 0;
            _genStatus = 'generating';
            _completedNfts = [];
          });
        }
        
        await for (final nft in ApiService().pollNFTJobs(jobIds.cast<String>())) {
          if (mounted) {
            setState(() {
              _completedNfts.add(nft);
              _sessionNfts.add(nft);
              _genCompleted++;
              _messageHistory.add(_ChatMessage(
                id: 'assistant-${DateTime.now().millisecondsSinceEpoch}',
                role: 'assistant',
                text: 'Here is an NFT I generated from "${nft.prompt}".',
                timestamp: DateTime.now(),
                imageUrl: nft.imageUrl,
                nftId: nft.id,
              ));
            });
            _updateCurrentSession();
            _loadBalance();
            _scrollToBottom();
          }
        }
        
        if (mounted) {
          setState(() {
            _genFailed = _genTotal - _genCompleted;
            _genStatus = _genFailed > 0 ? 'failed' : 'completed';
          });
          
          Future.delayed(const Duration(seconds: 3), () {
            if (mounted) setState(() => _isGenModalOpen = false);
          });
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
            _updateCurrentSession();
            _loadBalance();
            _scrollToBottom();
          }
        }
      }
    } catch (e) {
      if (mounted) {
        _showPopup('Error: ${e.toString()}', isError: true);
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
      endDrawer: _buildHistoryDrawer(),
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
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Neural Assistant', style: GoogleFonts.spaceGrotesk(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white), overflow: TextOverflow.ellipsis),
                  Text('v2.4 Core', style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.textTertiary)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(LucideIcons.history, color: Colors.white),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 16, left: 8),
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
          if (_isGenModalOpen) _buildProgressModal(),
          if (_fullscreenImageUrl != null) _buildFullscreenImageViewer(),
        ],
      ),
    );
  }

  Widget _buildHistoryDrawer() {
    return Drawer(
      backgroundColor: AppTheme.bgSecondary,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  const Icon(LucideIcons.history, color: AppTheme.neonCyan),
                  const SizedBox(width: 12),
                  Text('Chat History', style: GoogleFonts.spaceGrotesk(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: ElevatedButton.icon(
                icon: const Icon(LucideIcons.plus, size: 16),
                label: const Text('New Session'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonCyan.withOpacity(0.1),
                  foregroundColor: AppTheme.neonCyan,
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: AppTheme.neonCyan.withOpacity(0.3))),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  _startNewSession();
                },
              ),
            ),
            const SizedBox(height: 16),
            const Divider(color: Colors.white10),
            Expanded(
              child: _allSessions.isEmpty
                  ? Center(child: Text('No past sessions', style: GoogleFonts.inter(color: AppTheme.textSecondary)))
                  : ListView.builder(
                      itemCount: _allSessions.length,
                      itemBuilder: (context, index) {
                        final session = _allSessions[index];
                        final isSelected = session.id == _currentSessionId;
                        return ListTile(
                          title: Text(session.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: isSelected ? AppTheme.neonCyan : Colors.white, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                          subtitle: Text('${session.messages.length} messages', style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary)),
                          selected: isSelected,
                          selectedTileColor: AppTheme.neonCyan.withOpacity(0.1),
                          onTap: () {
                            Navigator.pop(context);
                            _loadSession(session.id);
                          },
                          trailing: IconButton(
                            icon: const Icon(LucideIcons.trash2, size: 16, color: AppTheme.textTertiary),
                            onPressed: () {
                              setState(() {
                                _allSessions.removeAt(index);
                                if (isSelected) _startNewSession();
                              });
                              _saveHistory();
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullscreenImageViewer() {
    return GestureDetector(
      onTap: () => setState(() => _fullscreenImageUrl = null),
      child: Container(
        color: Colors.black.withOpacity(0.95),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                panEnabled: true,
                minScale: 0.5,
                maxScale: 4.0,
                child: Image.network(_resolveImageUrl(_fullscreenImageUrl!)),
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              right: 16,
              child: GestureDetector(
                onTap: () => setState(() => _fullscreenImageUrl = null),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.2))),
                  child: const Icon(LucideIcons.x, color: Colors.white, size: 24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressModal() {
    final bool isGen = _genStatus == 'generating';
    final bool isCompleted = _genStatus == 'completed';
    final Color statusColor = isGen ? AppTheme.neonCyan : isCompleted ? AppTheme.neonGreen : Colors.redAccent;
    final IconData statusIcon = isGen ? Icons.hourglass_bottom : isCompleted ? LucideIcons.check : LucideIcons.alertTriangle;
    final String statusText = isGen ? 'Generating NFTs' : isCompleted ? 'Generation Complete' : 'Generation Failed';
    final double progress = _genTotal > 0 ? (_genCompleted + _genFailed) / _genTotal : 0.0;

    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.85,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.bgSecondary,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: statusColor.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(10), border: Border.all(color: statusColor.withOpacity(0.3))),
                  child: Icon(statusIcon, color: statusColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(statusText, style: GoogleFonts.spaceGrotesk(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      Text('$_genCompleted of $_genTotal completed${_genFailed > 0 ? " · $_genFailed failed" : ""}', style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              height: 8,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(4)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${(progress * 100).round()}%', style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary)),
                Text('$_genCompleted done${_genFailed > 0 ? ", $_genFailed failed" : ""}', style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
            if (_completedNfts.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Recently Generated', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _completedNfts.take(4).map((nft) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(_resolveImageUrl(nft.imageUrl), width: 48, height: 48, fit: BoxFit.cover),
                )).toList(),
              ),
            ]
          ],
        ),
      ),
    );
  }

  Future<void> _downloadAndShareImage(String imageUrl) async {
    try {
      final url = _resolveImageUrl(imageUrl);
      final tempDir = await getTemporaryDirectory();
      final savePath = '${tempDir.path}/nft_${DateTime.now().millisecondsSinceEpoch}.png';
      
      await Dio().download(url, savePath);
      
      await Share.shareXFiles(
        [XFile(savePath)],
        text: 'Check out this NFT I generated on Xora!',
      );
    } catch (e) {
      if (mounted) {
        _showPopup('Failed to share image: $e', isError: true);
      }
    }
  }

  void _showTransferBottomSheet(_ChatMessage msg) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bgSecondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppTheme.neonGreen.withOpacity(0.15), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.neonGreen.withOpacity(0.3))),
                  child: const Icon(LucideIcons.check, color: AppTheme.neonGreen, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Transfer NFT', style: GoogleFonts.spaceGrotesk(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      Text('Move to your collection', style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(LucideIcons.x, color: AppTheme.textSecondary), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.glassBorder)),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(_resolveImageUrl(msg.imageUrl!), width: 48, height: 48, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text('AI Generated NFT', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold))),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('This NFT will be moved to My NFTs and saved permanently in your collection.', style: GoogleFonts.inter(fontSize: 14, color: Colors.white, height: 1.5)),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(LucideIcons.check, size: 18),
                label: const Text('Confirm Transfer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonGreen,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  Navigator.pop(context);
                  try {
                    await ApiService().transferNFTToCollection(msg.nftId!);
                    if (mounted) {
                      _showPopup('Transferred to My NFTs');
                    }
                  } catch (e) {
                    if (mounted) _showPopup('Failed to transfer: $e', isError: true);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteBottomSheet(_ChatMessage msg) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bgSecondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.red.withOpacity(0.15), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.red.withOpacity(0.3))),
                  child: const Icon(LucideIcons.trash2, color: Colors.redAccent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Delete NFT', style: GoogleFonts.spaceGrotesk(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      Text('This action cannot be undone', style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(LucideIcons.x, color: AppTheme.textSecondary), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.glassBorder)),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(_resolveImageUrl(msg.imageUrl!), width: 48, height: 48, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text('AI Generated NFT', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold))),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('This NFT will be permanently deleted. This action cannot be reversed.', style: GoogleFonts.inter(fontSize: 14, color: Colors.redAccent, height: 1.5)),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(LucideIcons.trash2, size: 18),
                label: const Text('Confirm Delete'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  Navigator.pop(context);
                  try {
                    await ApiService().deleteNFT(msg.nftId!);
                    if (mounted) {
                      setState(() {
                        _messageHistory.removeWhere((m) => m.id == msg.id);
                      });
                      _showPopup('NFT deleted');
                    }
                  } catch (e) {
                    if (mounted) _showPopup('Failed to delete: $e', isError: true);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageActions(_ChatMessage msg) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildActionIconButton(LucideIcons.edit3, () => _showMetadataEditor(msg.nftId!)),
          _buildActionIconButton(LucideIcons.imagePlus, () {
            setState(() {
              _referenceNftId = msg.nftId;
              _referenceImageUrl = msg.imageUrl;
            });
            _showPopup('Set as reference image');
          }),
          _buildActionIconButton(LucideIcons.send, () => _showTransferBottomSheet(msg)),
          _buildActionIconButton(LucideIcons.download, () => _downloadAndShareImage(msg.imageUrl!)),
          _buildActionIconButton(LucideIcons.trash2, () => _showDeleteBottomSheet(msg), color: Colors.redAccent),
        ],
      ),
    );
  }

  void _showMetadataEditor(String nftId) {
    final index = _sessionNfts.indexWhere((n) => n.id == nftId);
    if (index == -1) {
      _showPopup('NFT data not found in current session', isError: true);
      return;
    }
    final nft = _sessionNfts[index];
    
    String tempName = nft.metadata?.name ?? '';
    String tempDesc = nft.metadata?.description ?? '';
    List<NFTAttribute> tempTraits = List.from(nft.metadata?.attributes ?? []);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgSecondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 24, right: 24, top: 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppTheme.neonCyan.withOpacity(0.15), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.neonCyan.withOpacity(0.3))),
                        child: const Icon(LucideIcons.edit3, color: AppTheme.neonCyan, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Edit Metadata & Traits', style: GoogleFonts.spaceGrotesk(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                            Text('Customize your NFT properties', style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                      IconButton(icon: const Icon(LucideIcons.x, color: AppTheme.textSecondary), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  Text('NFT NAME', style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.textTertiary, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.glassBorder)),
                    child: TextField(
                      controller: TextEditingController(text: tempName)..selection = TextSelection.collapsed(offset: tempName.length),
                      onChanged: (v) => tempName = v,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), border: InputBorder.none, hintText: 'Enter NFT Name', hintStyle: TextStyle(color: AppTheme.textTertiary)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  Text('DESCRIPTION', style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.textTertiary, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.glassBorder)),
                    child: TextField(
                      controller: TextEditingController(text: tempDesc)..selection = TextSelection.collapsed(offset: tempDesc.length),
                      onChanged: (v) => tempDesc = v,
                      maxLines: 3,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), border: InputBorder.none, hintText: 'Enter NFT Description', hintStyle: TextStyle(color: AppTheme.textTertiary)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('CUSTOM TRAITS', style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.textTertiary, fontWeight: FontWeight.bold)),
                      TextButton.icon(
                        onPressed: () => setModalState(() => tempTraits.add(NFTAttribute(traitType: '', value: ''))),
                        icon: const Icon(LucideIcons.plus, size: 14, color: AppTheme.neonCyan),
                        label: Text('ADD TRAIT', style: GoogleFonts.jetBrainsMono(fontSize: 10, color: AppTheme.neonCyan, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  
                  ...tempTraits.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final trait = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.glassBorder)),
                              child: TextField(
                                controller: TextEditingController(text: trait.traitType)..selection = TextSelection.collapsed(offset: trait.traitType.length),
                                onChanged: (v) => tempTraits[idx] = NFTAttribute(traitType: v, value: trait.value),
                                style: const TextStyle(color: Colors.white, fontSize: 14),
                                decoration: InputDecoration(contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), border: InputBorder.none, hintText: 'e.g. Background', hintStyle: TextStyle(color: AppTheme.textTertiary)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(color: AppTheme.cardSurface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.glassBorder)),
                              child: TextField(
                                controller: TextEditingController(text: trait.value)..selection = TextSelection.collapsed(offset: trait.value.length),
                                onChanged: (v) => tempTraits[idx] = NFTAttribute(traitType: trait.traitType, value: v),
                                style: const TextStyle(color: Colors.white, fontSize: 14),
                                decoration: InputDecoration(contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), border: InputBorder.none, hintText: 'e.g. Neon Purple', hintStyle: TextStyle(color: AppTheme.textTertiary)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(LucideIcons.trash2, color: Colors.redAccent, size: 18),
                            onPressed: () => setModalState(() => tempTraits.removeAt(idx)),
                          ),
                        ],
                      ),
                    );
                  }),
                  if (tempTraits.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: AppTheme.neonCyan.withOpacity(0.02), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.neonCyan.withOpacity(0.2), style: BorderStyle.none)),
                      child: Text('No custom traits yet. Click "ADD TRAIT".', textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary)),
                    ),
                    
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Cancel', style: GoogleFonts.inter(color: AppTheme.textSecondary)),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(context);
                          try {
                            await ApiService().updateNFTMetadata(nftId, name: tempName, description: tempDesc, attributes: tempTraits);
                            if (mounted) _showPopup('Metadata saved successfully!');
                          } catch (e) {
                            if (mounted) _showPopup('Failed to save metadata: $e', isError: true);
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.neonCyan, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        child: const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActionIconButton(IconData icon, VoidCallback onPressed, {Color color = Colors.white}) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.all(6.0),
        child: Icon(icon, size: 16, color: color),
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
                            GestureDetector(
                              onTap: () => setState(() => _fullscreenImageUrl = msg.imageUrl),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Stack(
                                  children: [
                                    Image.network(_resolveImageUrl(msg.imageUrl!), fit: BoxFit.cover),
                                    if (msg.nftId != null)
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: _buildImageActions(msg),
                                      ),
                                  ],
                                ),
                              ),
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_referenceImageUrl != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(_resolveImageUrl(_referenceImageUrl!), width: 48, height: 48, fit: BoxFit.cover),
                        ),
                        Positioned(
                          right: -6, top: -6,
                          child: GestureDetector(
                            onTap: () => setState(() { _referenceImageUrl = null; _referenceNftId = null; }),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                              child: const Icon(LucideIcons.x, size: 12, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Container(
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
              ],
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

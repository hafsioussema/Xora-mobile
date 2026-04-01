import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animated_background.dart';
import '../../services/chat_api_service.dart';
import 'widgets/chat_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({Key? key}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ChatApiService _chatService = ChatApiService();
  
  // Session management
  List<ChatSession> _sessions = [];
  String? _currentSessionId;
  
  // Chat state
  List<ChatMessage> _messages = [];
  bool _isTyping = false;
  bool _isLoading = true;
  bool _isLoadingSessions = true;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() => _isLoadingSessions = true);
    try {
      final sessions = await _chatService.getChatSessions();
      setState(() {
        _sessions = sessions;
        if (sessions.isNotEmpty && _currentSessionId == null) {
          _currentSessionId = sessions.first.sessionId;
          _loadSessionMessages(_currentSessionId!);
        } else if (sessions.isEmpty) {
          _createNewSession();
        }
        _isLoadingSessions = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingSessions = false;
        _messages = [
          ChatMessage(
            id: "1",
            role: 'model',
            content: "Greetings terminal user. I am the Omni-Chain Agent. I can generate Smart Contracts, run Security Audits, and answer Web3 technical questions. How may I assist your infrastructure today?",
            type: 'text'
          )
        ];
      });
    }
  }

  Future<void> _loadSessionMessages(String sessionId) async {
    setState(() => _isLoading = true);
    try {
      final messages = await _chatService.getSessionMessages(sessionId);
      setState(() {
        if (messages.isEmpty) {
          _messages = [
            ChatMessage(
              id: "welcome",
              role: 'model',
              content: "Greetings terminal user. I am the Omni-Chain Agent. I can generate Smart Contracts, run Security Audits, and answer Web3 technical questions. How may I assist your infrastructure today?",
              type: 'text'
            )
          ];
        } else {
          _messages = messages;
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _messages = [
          ChatMessage(
            id: "welcome",
            role: 'model',
            content: "Greetings terminal user. I am the Omni-Chain Agent. I can generate Smart Contracts, run Security Audits, and answer Web3 technical questions. How may I assist your infrastructure today?",
            type: 'text'
          )
        ];
        _isLoading = false;
      });
    }
  }

  Future<void> _createNewSession() async {
    final session = await _chatService.createChatSession();
    if (session != null) {
      setState(() {
        _sessions.insert(0, session);
        _currentSessionId = session.sessionId;
        _messages = [
          ChatMessage(
            id: "welcome",
            role: 'model',
            content: "Greetings terminal user. I am the Omni-Chain Agent. I can generate Smart Contracts, run Security Audits, and answer Web3 technical questions. How may I assist your infrastructure today?",
            type: 'text'
          )
        ];
      });
      Navigator.of(context).pop(); // Close drawer
    }
  }

  Future<void> _deleteSession(String sessionId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardSurface,
        title: Text(
          'Delete Chat?',
          style: GoogleFonts.spaceGrotesk(color: Colors.white),
        ),
        content: Text(
          'This will permanently delete this conversation.',
          style: GoogleFonts.inter(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(color: AppTheme.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Delete',
              style: GoogleFonts.inter(color: AppTheme.errorRed, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _chatService.deleteSession(sessionId);
      if (success && mounted) {
        setState(() {
          _sessions.removeWhere((s) => s.sessionId == sessionId);
          if (_currentSessionId == sessionId) {
            if (_sessions.isNotEmpty) {
              _currentSessionId = _sessions.first.sessionId;
              _loadSessionMessages(_currentSessionId!);
            } else {
              _createNewSession();
            }
          }
        });
      }
    }
  }

  Future<void> _renameSession(ChatSession session) async {
    final controller = TextEditingController(text: session.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardSurface,
        title: Text(
          'Rename Chat',
          style: GoogleFonts.spaceGrotesk(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          style: GoogleFonts.inter(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Enter new title',
            hintStyle: GoogleFonts.inter(color: AppTheme.textSecondary),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppTheme.glassBorder),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(color: AppTheme.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(
              'Save',
              style: GoogleFonts.inter(color: AppTheme.neonCyan, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (newTitle != null && newTitle.isNotEmpty) {
      final success = await _chatService.renameSession(session.sessionId, newTitle);
      if (success && mounted) {
        setState(() {
          final index = _sessions.indexWhere((s) => s.sessionId == session.sessionId);
          if (index != -1) {
            _sessions[index] = ChatSession(
              sessionId: session.sessionId,
              title: newTitle,
              pinned: session.pinned,
              messageCount: session.messageCount,
              preview: session.preview,
              updatedAt: session.updatedAt,
              createdAt: session.createdAt,
            );
          }
        });
      }
    }
  }

  Future<void> _togglePinSession(ChatSession session) async {
    final success = await _chatService.pinSession(session.sessionId, !session.pinned);
    if (success && mounted) {
      setState(() {
        final index = _sessions.indexWhere((s) => s.sessionId == session.sessionId);
        if (index != -1) {
          _sessions[index] = ChatSession(
            sessionId: session.sessionId,
            title: session.title,
            pinned: !session.pinned,
            messageCount: session.messageCount,
            preview: session.preview,
            updatedAt: session.updatedAt,
            createdAt: session.createdAt,
          );
          // Sort: pinned first
          _sessions.sort((a, b) {
            if (a.pinned == b.pinned) {
              return b.updatedAt.compareTo(a.updatedAt);
            }
            return a.pinned ? -1 : 1;
          });
        }
      });
    }
  }

  void _selectSession(String sessionId) {
    setState(() => _currentSessionId = sessionId);
    _loadSessionMessages(sessionId);
    Navigator.of(context).pop(); // Close drawer
  }

  void _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    // Create session if none exists
    if (_currentSessionId == null) {
      await _createNewSession();
      if (_currentSessionId == null) return;
    }

    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'user',
      content: text,
      type: 'text',
    );

    setState(() {
      _messages.add(userMsg);
      _isTyping = true;
    });

    _textController.clear();
    _scrollToBottom();

    final response = await _chatService.sendMessage(
      text, 
      _messages,
      sessionId: _currentSessionId,
    );

    setState(() {
      _messages.add(response);
      _isTyping = false;
    });

    _scrollToBottom();
    _loadSessions(); // Refresh session list
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildSessionDrawer() {
    final pinnedSessions = _sessions.where((s) => s.pinned).toList();
    final unpinnedSessions = _sessions.where((s) => !s.pinned).toList();

    return Drawer(
      backgroundColor: AppTheme.bgPrimary,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 16,
              left: 16,
              right: 16,
              bottom: 16,
            ),
            decoration: BoxDecoration(
              color: AppTheme.cardSurface.withOpacity(0.8),
              border: Border(bottom: BorderSide(color: AppTheme.glassBorder)),
            ),
            child: Row(
              children: [
                Icon(Icons.smart_toy, color: AppTheme.neonCyan),
                const SizedBox(width: 12),
                Text(
                  'Conversations',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.add, color: AppTheme.neonCyan),
                  onPressed: _createNewSession,
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoadingSessions
              ? Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.neonCyan),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _sessions.isEmpty ? 1 : _sessions.length + (pinnedSessions.isNotEmpty ? 1 : 0) + (unpinnedSessions.isNotEmpty ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_sessions.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            children: [
                              Icon(Icons.chat_bubble_outline, color: AppTheme.textSecondary, size: 48),
                              const SizedBox(height: 16),
                              Text(
                                'No conversations yet',
                                style: GoogleFonts.inter(color: AppTheme.textSecondary),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _createNewSession,
                                child: Text(
                                  'Start a new chat',
                                  style: GoogleFonts.inter(color: AppTheme.neonCyan),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // Build list with sections
                    int currentIndex = 0;
                    
                    // Pinned section
                    if (pinnedSessions.isNotEmpty) {
                      if (index == currentIndex) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: Text(
                            'PINNED',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textSecondary,
                              letterSpacing: 1,
                            ),
                          ),
                        );
                      }
                      currentIndex++;
                      if (index < currentIndex + pinnedSessions.length) {
                        final session = pinnedSessions[index - currentIndex];
                        return _buildSessionTile(session);
                      }
                      currentIndex += pinnedSessions.length;
                    }
                    
                    // Recent section
                    if (unpinnedSessions.isNotEmpty) {
                      if (index == currentIndex) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                          child: Text(
                            'RECENT',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textSecondary,
                              letterSpacing: 1,
                            ),
                          ),
                        );
                      }
                      currentIndex++;
                      if (index < currentIndex + unpinnedSessions.length) {
                        final session = unpinnedSessions[index - currentIndex];
                        return _buildSessionTile(session);
                      }
                    }
                    
                    return const SizedBox.shrink();
                  },
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionTile(ChatSession session) {
    final isActive = session.sessionId == _currentSessionId;

    return ListTile(
      leading: Icon(
        session.pinned ? Icons.push_pin : Icons.chat_bubble_outline,
        color: session.pinned ? Colors.amber : AppTheme.textSecondary,
        size: 20,
      ),
      title: Text(
        session.title,
        style: GoogleFonts.inter(
          color: isActive ? AppTheme.neonCyan : Colors.white,
          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          fontSize: 14,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: session.preview != null && session.preview!.isNotEmpty
        ? Text(
            session.preview!,
            style: GoogleFonts.inter(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          )
        : null,
      tileColor: isActive ? AppTheme.neonCyan.withOpacity(0.1) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: isActive 
          ? BorderSide(color: AppTheme.neonCyan.withOpacity(0.3))
          : BorderSide.none,
      ),
      onTap: () => _selectSession(session.sessionId),
      trailing: PopupMenuButton<String>(
        icon: Icon(Icons.more_vert, color: AppTheme.textSecondary, size: 18),
        color: AppTheme.cardSurface,
        onSelected: (value) {
          switch (value) {
            case 'pin':
              _togglePinSession(session);
              break;
            case 'rename':
              _renameSession(session);
              break;
            case 'delete':
              _deleteSession(session.sessionId);
              break;
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 'pin',
            child: Row(
              children: [
                Icon(
                  session.pinned ? Icons.push_pin_outlined : Icons.push_pin,
                  color: Colors.amber,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  session.pinned ? 'Unpin' : 'Pin',
                  style: GoogleFonts.inter(color: Colors.white),
                ),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'rename',
            child: Row(
              children: [
                Icon(Icons.edit, color: AppTheme.neonCyan, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Rename',
                  style: GoogleFonts.inter(color: Colors.white),
                ),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(Icons.delete_outline, color: AppTheme.errorRed, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Delete',
                  style: GoogleFonts.inter(color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      drawer: _buildSessionDrawer(),
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu, color: AppTheme.neonCyan),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Row(
          children: [
            Icon(Icons.smart_toy, color: AppTheme.neonCyan),
            const SizedBox(width: 8),
            Text(
              'Omni-Chain Agent',
              style: GoogleFonts.spaceGrotesk(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        backgroundColor: AppTheme.cardSurface.withOpacity(0.8),
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: AppTheme.glassBorder)),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add_comment, color: AppTheme.neonCyan),
            onPressed: _createNewSession,
          ),
        ],
      ),
      body: Stack(
        children: [
          const AnimatedBackground(),
          Column(
            children: [
              Expanded(
                child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.neonCyan),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16.0),
                      itemCount: _messages.length + (_isTyping ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _messages.length && _isTyping) {
                          return _buildTypingIndicator();
                        }
                        return ChatBubble(message: _messages[index]);
                      },
                    ),
              ),
              _buildInputArea(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.cardSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.neonCyan.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.neonCyan),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  "Agent is compiling...",
                  style: GoogleFonts.jetBrainsMono(
                    color: AppTheme.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16.0).copyWith(
        bottom: MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: AppTheme.bgPrimary.withOpacity(0.9),
        border: Border(top: BorderSide(color: AppTheme.glassBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.cardSurface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.glassBorder),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  const Icon(Icons.bolt, color: AppTheme.neonCyan, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      style: GoogleFonts.inter(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Initialize command sequence...",
                        hintStyle: GoogleFonts.inter(
                          color: AppTheme.textTertiary,
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                      ),
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: _isTyping || _isLoading ? null : _sendMessage,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.neonCyan.withOpacity(0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                Icons.send,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

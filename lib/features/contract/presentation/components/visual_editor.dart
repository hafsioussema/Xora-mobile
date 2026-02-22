import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/services/api_service.dart';

/// Visual Editor – mobile counterpart of the web VisualEditor.
/// Includes structure tree, AI‑assisted editing, and compile check.
class VisualEditor extends StatefulWidget {
  final String code;
  final String? contractName;
  final ValueChanged<String>? onCodeChanged;

  const VisualEditor({
    super.key,
    required this.code,
    this.contractName,
    this.onCodeChanged,
  });

  @override
  State<VisualEditor> createState() => _VisualEditorState();
}

class _VisualEditorState extends State<VisualEditor>
    with SingleTickerProviderStateMixin {
  final ApiService _api = ApiService();
  late TextEditingController _editController;
  late FocusNode _editFocusNode;
  late TabController _tabController;

  bool _isEditing = false;
  bool _isModified = false;
  bool _copied = false;

  // Structure
  Map<String, dynamic>? _structure;
  bool _structureLoading = false;

  // AI Edit
  final TextEditingController _aiController = TextEditingController();
  bool _aiLoading = false;
  Map<String, dynamic>? _aiResult;
  String? _previousCode;

  // Compile
  bool _compileLoading = false;
  Map<String, dynamic>? _compileResult;

  // Navigation
  int? _highlightedLine;

  @override
  void initState() {
    super.initState();
    _editController = TextEditingController(text: widget.code);
    _editFocusNode = FocusNode();
    _tabController = TabController(length: 3, vsync: this);
    _parseStructure();
  }

  @override
  void didUpdateWidget(VisualEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code && !_isEditing) {
      _editController.text = widget.code;
      _isModified = false;
      _parseStructure();
    }
  }

  @override
  void dispose() {
    _editController.dispose();
    _editFocusNode.dispose();
    _aiController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  String get _currentCode => _isEditing ? _editController.text : widget.code;

  // ─── API calls ───

  Future<void> _parseStructure() async {
    if (_currentCode.isEmpty) return;
    setState(() => _structureLoading = true);
    try {
      final result = await _api.parseStructure(_currentCode);
      setState(() => _structure = result);
    } catch (_) {
      // Fallback: local regex parsing
      setState(() => _structure = _localParse(_currentCode));
    } finally {
      setState(() => _structureLoading = false);
    }
  }

  Future<void> _runAiEdit() async {
    final instruction = _aiController.text.trim();
    if (instruction.isEmpty) return;
    setState(() => _aiLoading = true);
    try {
      final result = await _api.aiEdit(_currentCode, instruction);
      final editedCode = result['editedCode'] as String? ?? _currentCode;
      setState(() {
        _previousCode = _currentCode;
        _aiResult = result;
        _isModified = true;
      });
      _editController.text = editedCode;
      widget.onCodeChanged?.call(editedCode);
      _parseStructure();
    } catch (e) {
      _showSnack('AI edit failed: $e', isError: true);
    } finally {
      setState(() => _aiLoading = false);
    }
  }

  Future<void> _compileCheck() async {
    setState(() => _compileLoading = true);
    try {
      final result = await _api.compileCheck(_currentCode);
      setState(() => _compileResult = result);
    } catch (e) {
      _showSnack('Compile check failed: $e', isError: true);
    } finally {
      setState(() => _compileLoading = false);
    }
  }

  void _undoAiEdit() {
    if (_previousCode == null) return;
    _editController.text = _previousCode!;
    widget.onCodeChanged?.call(_previousCode!);
    setState(() {
      _previousCode = null;
      _aiResult = null;
    });
    _parseStructure();
  }

  void _copyCode() async {
    await Clipboard.setData(ClipboardData(text: _currentCode));
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _startEditing() {
    _editController.text = _currentCode;
    setState(() => _isEditing = true);
    _editFocusNode.requestFocus();
  }

  void _saveEdit() {
    final code = _editController.text;
    widget.onCodeChanged?.call(code);
    setState(() {
      _isEditing = false;
      _isModified = false;
    });
    _parseStructure();
  }

  void _cancelEdit() {
    _editController.text = widget.code;
    setState(() {
      _isEditing = false;
      _isModified = false;
    });
  }

  void _navigateToLine(int line) {
    setState(() => _highlightedLine = line);
    // Switch to code tab if not already
    _tabController.animateTo(0);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _highlightedLine = null);
    });
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.errorColor : AppTheme.successColor,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ─── Local fallback parser ───

  Map<String, dynamic> _localParse(String code) {
    final lines = code.split('\n');
    final functions = <Map<String, dynamic>>[];
    final variables = <Map<String, dynamic>>[];
    final events = <Map<String, dynamic>>[];

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      final fnMatch = RegExp(r'function\s+(\w+)\s*\(').firstMatch(line);
      if (fnMatch != null) {
        final vis = line.contains('external')
            ? 'external'
            : line.contains('internal')
                ? 'internal'
                : line.contains('private')
                    ? 'private'
                    : 'public';
        functions.add({
          'name': fnMatch.group(1),
          'visibility': vis,
          'line': i + 1,
        });
      }
      if (RegExp(r'^\s*(uint|int|bool|string|address|bytes|mapping)\b')
          .hasMatch(line)) {
        final nameMatch = RegExp(r'(\w+)\s*[;=]').firstMatch(line);
        if (nameMatch != null) {
          variables.add({
            'name': nameMatch.group(1),
            'type': line.split(' ').first.trim(),
            'line': i + 1,
          });
        }
      }
      if (line.startsWith('event ')) {
        final evMatch = RegExp(r'event\s+(\w+)').firstMatch(line);
        if (evMatch != null) {
          events.add({'name': evMatch.group(1), 'line': i + 1});
        }
      }
    }

    return {
      'functions': functions,
      'variables': variables,
      'events': events,
    };
  }

  // ─── BUILD ───

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardSurface.withOpacity(0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(),
          _buildAiBar(),
          _buildTabBar(),
          SizedBox(
            height: 380,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCodeTab(),
                _buildStructureTab(),
                _buildCompileTab(),
              ],
            ),
          ),
          _buildStatusBar(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppTheme.glassBorder),
        ),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.fileCode2, size: 16, color: AppTheme.neonCyan),
          const SizedBox(width: 8),
          Text(
            widget.contractName ?? 'Contract.sol',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (_isModified) ...[
            const SizedBox(width: 6),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.neonOrange,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.neonOrange.withAlpha(100),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ],
          const Spacer(),
          // Actions
          _actionButton(
            icon: _copied ? LucideIcons.check : LucideIcons.copy,
            color: _copied ? AppTheme.successColor : AppTheme.textTertiary,
            onPressed: _copyCode,
          ),
          const SizedBox(width: 6),
          if (_isEditing) ...[
            _actionButton(
              icon: LucideIcons.save,
              color: AppTheme.successColor,
              onPressed: _saveEdit,
            ),
            const SizedBox(width: 6),
            _actionButton(
              icon: LucideIcons.x,
              color: AppTheme.errorColor,
              onPressed: _cancelEdit,
            ),
          ] else
            _actionButton(
              icon: LucideIcons.pencil,
              color: AppTheme.neonBlue,
              onPressed: _startEditing,
            ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withAlpha(15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withAlpha(40)),
        ),
        child: Icon(icon, size: 14, color: color),
      ),
    );
  }

  // ─── AI Edit Bar ───

  Widget _buildAiBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.neonPurple.withAlpha(8),
        border: Border(
          bottom: BorderSide(color: AppTheme.neonPurple.withAlpha(30)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(LucideIcons.sparkles, size: 14, color: AppTheme.neonPurple),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _aiController,
                  enabled: !_aiLoading,
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. "Add a pause function" ...',
                    hintStyle: TextStyle(
                      color: AppTheme.textTertiary,
                      fontSize: 12,
                    ),
                    isDense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    filled: true,
                    fillColor: AppTheme.glassBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: AppTheme.neonPurple.withAlpha(40)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: AppTheme.neonPurple.withAlpha(40)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          BorderSide(color: AppTheme.neonPurple.withAlpha(100)),
                    ),
                  ),
                  onSubmitted: (_) => _runAiEdit(),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _aiLoading ? null : _runAiEdit,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppTheme.neonPurple, const Color(0xFF6D28D9)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: _aiLoading
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(LucideIcons.send, size: 14, color: Colors.white),
                ),
              ),
            ],
          ),
          if (_aiResult != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _aiResult!['explanation'] as String? ?? 'Changes applied',
                    style: TextStyle(
                      color: AppTheme.textTertiary,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_previousCode != null) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _undoAiEdit,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.errorColor.withAlpha(20),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppTheme.errorColor.withAlpha(50),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.undo2,
                              size: 10, color: AppTheme.errorColor),
                          const SizedBox(width: 4),
                          Text(
                            'Undo',
                            style: TextStyle(
                              color: AppTheme.errorColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ─── Tab Bar ───

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppTheme.glassBorder),
        ),
      ),
      child: TabBar(
        controller: _tabController,
        labelColor: AppTheme.neonCyan,
        unselectedLabelColor: AppTheme.textTertiary,
        indicatorColor: AppTheme.neonCyan,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
            const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        tabs: [
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.code2, size: 14),
                const SizedBox(width: 6),
                const Text('Code'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.listTree, size: 14),
                const SizedBox(width: 6),
                const Text('Structure'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.play, size: 14),
                const SizedBox(width: 6),
                const Text('Compile'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Code Tab ───

  Widget _buildCodeTab() {
    final lines = _currentCode.split('\n');
    if (_isEditing) {
      return TextField(
        controller: _editController,
        focusNode: _editFocusNode,
        maxLines: null,
        expands: true,
        style: TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 12,
          color: AppTheme.textPrimary,
          height: 1.55,
        ),
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: InputBorder.none,
          fillColor: AppTheme.bgPrimary.withAlpha(130),
          filled: true,
        ),
        onChanged: (_) => setState(() => _isModified = true),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Line numbers
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(lines.length, (i) {
                final lineNo = i + 1;
                final isHighlighted = lineNo == _highlightedLine;
                final isError = _compileResult != null &&
                    (_compileResult!['errors'] as List?)
                            ?.any((e) => e['line'] == lineNo) ==
                        true;
                return SizedBox(
                  height: 20,
                  child: Text(
                    '$lineNo',
                    style: TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 11,
                      color: isError
                          ? AppTheme.errorColor
                          : isHighlighted
                              ? AppTheme.neonCyan
                              : AppTheme.textTertiary.withAlpha(60),
                      fontWeight:
                          (isHighlighted || isError) ? FontWeight.w700 : null,
                    ),
                  ),
                );
              }),
            ),
          ),
          Container(width: 1, color: AppTheme.glassBorder),
          // Code
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(lines.length, (i) {
                  final lineNo = i + 1;
                  final isHighlighted = lineNo == _highlightedLine;
                  return Container(
                    height: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: isHighlighted
                        ? BoxDecoration(
                            color: AppTheme.neonCyan.withAlpha(12),
                            border: Border(
                              left: BorderSide(
                                  color: AppTheme.neonCyan, width: 2),
                            ),
                          )
                        : null,
                    child: _buildHighlightedLine(lines[i]),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightedLine(String line) {
    // Simple syntax highlighting
    final spans = <TextSpan>[];
    final patterns = [
      (RegExp(r'//.*$'), const Color(0xFF6A9955), true), // comments
      (
        RegExp(
            r'\b(pragma|solidity|contract|function|modifier|event|struct|enum|mapping|require|import|returns?|if|else|for|while|emit|constructor|public|private|internal|external|view|pure|payable|memory|storage|calldata|override|virtual|abstract|interface|library|is|using|new|delete|assembly)\b'),
        const Color(0xFF569CD6),
        false
      ), // keywords
      (RegExp(r""""[^"]*"|'[^']*'"""), const Color(0xFFCE9178), false), // strings
      (
        RegExp(r'\b(uint\d*|int\d*|bool|string|address|bytes\d*)\b'),
        const Color(0xFF4EC9B0),
        false
      ), // types
      (RegExp(r'\b\d+\b'), const Color(0xFFB5CEA8), false), // numbers
    ];

    // Simple approach: highlight first match per line (good enough for mobile)
    String remaining = line;
    int offset = 0;

    while (remaining.isNotEmpty) {
      Match? bestMatch;
      Color? bestColor;
      bool bestItalic = false;

      for (final (pattern, color, italic) in patterns) {
        final m = pattern.firstMatch(remaining);
        if (m != null && (bestMatch == null || m.start < bestMatch.start)) {
          bestMatch = m;
          bestColor = color;
          bestItalic = italic;
        }
      }

      if (bestMatch == null) {
        spans.add(TextSpan(text: remaining));
        break;
      }

      if (bestMatch.start > 0) {
        spans.add(TextSpan(text: remaining.substring(0, bestMatch.start)));
      }
      spans.add(TextSpan(
        text: bestMatch.group(0),
        style: TextStyle(
          color: bestColor,
          fontStyle: bestItalic ? FontStyle.italic : null,
        ),
      ));
      remaining = remaining.substring(bestMatch.end);
      offset += bestMatch.end;
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 12,
          color: const Color(0xFFD4D4D4),
          height: 1.55,
        ),
        children: spans,
      ),
      maxLines: 1,
      overflow: TextOverflow.visible,
    );
  }

  // ─── Structure Tab ───

  Widget _buildStructureTab() {
    if (_structureLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.neonCyan,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Parsing structure...',
              style: TextStyle(color: AppTheme.textTertiary, fontSize: 12),
            ),
          ],
        ),
      );
    }

    if (_structure == null) {
      return Center(
        child: Text(
          'No structure available',
          style: TextStyle(color: AppTheme.textTertiary, fontSize: 12),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _buildStructureSection(
          'Functions',
          LucideIcons.functionSquare,
          AppTheme.neonPurple,
          (_structure!['functions'] as List?) ?? [],
          (item) => '${item['visibility'] ?? 'public'}',
        ),
        _buildStructureSection(
          'State Variables',
          LucideIcons.database,
          AppTheme.neonGreen,
          (_structure!['variables'] as List?) ?? [],
          (item) => '${item['type'] ?? ''}',
        ),
        _buildStructureSection(
          'Events',
          LucideIcons.zap,
          AppTheme.neonOrange,
          (_structure!['events'] as List?) ?? [],
          null,
        ),
        if ((_structure!['modifiers'] as List?)?.isNotEmpty == true)
          _buildStructureSection(
            'Modifiers',
            LucideIcons.shield,
            AppTheme.neonCyan,
            _structure!['modifiers'] as List,
            null,
          ),
        if ((_structure!['structs'] as List?)?.isNotEmpty == true)
          _buildStructureSection(
            'Structs',
            LucideIcons.box,
            AppTheme.neonBlue,
            _structure!['structs'] as List,
            null,
          ),
      ],
    );
  }

  Widget _buildStructureSection(
    String title,
    IconData icon,
    Color color,
    List items,
    String Function(dynamic)? subtitle,
  ) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppTheme.glassBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${items.length}',
                  style: TextStyle(
                    color: AppTheme.textTertiary,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
        ),
        ...items.map((item) {
          final name = item['name'] as String? ?? '?';
          final line = item['line'] as int?;
          return InkWell(
            onTap: line != null ? () => _navigateToLine(line) : null,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withAlpha(120),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    name,
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'JetBrains Mono',
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      subtitle(item),
                      style: TextStyle(
                        color: AppTheme.textTertiary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (line != null)
                    Text(
                      'L$line',
                      style: TextStyle(
                        color: AppTheme.textTertiary,
                        fontSize: 10,
                        fontFamily: 'JetBrains Mono',
                      ),
                    ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 4),
      ],
    );
  }

  // ─── Compile Tab ───

  Widget _buildCompileTab() {
    return Column(
      children: [
        const SizedBox(height: 16),
        // Compile button
        Center(
          child: GestureDetector(
            onTap: _compileLoading ? null : _compileCheck,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _compileLoading
                      ? [Colors.grey, Colors.grey.shade700]
                      : [AppTheme.neonCyan, const Color(0xFF06B6D4)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: _compileLoading
                    ? null
                    : [
                        BoxShadow(
                          color: AppTheme.neonCyan.withAlpha(40),
                          blurRadius: 12,
                        ),
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _compileLoading
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(LucideIcons.play, size: 16, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    _compileLoading ? 'Compiling...' : 'Compile Check',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Results
        if (_compileResult != null)
          Expanded(
            child: _buildCompileResults(),
          ),
      ],
    );
  }

  Widget _buildCompileResults() {
    final success = _compileResult!['success'] == true;
    final errors = (_compileResult!['errors'] as List?) ?? [];
    final warnings = (_compileResult!['warnings'] as List?) ?? [];

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        // Status header
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: success
                ? AppTheme.successColor.withAlpha(15)
                : AppTheme.errorColor.withAlpha(15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: success
                  ? AppTheme.successColor.withAlpha(40)
                  : AppTheme.errorColor.withAlpha(40),
            ),
          ),
          child: Row(
            children: [
              Icon(
                success ? LucideIcons.checkCircle : LucideIcons.xCircle,
                size: 18,
                color: success ? AppTheme.successColor : AppTheme.errorColor,
              ),
              const SizedBox(width: 10),
              Text(
                success ? 'Compilation Successful' : 'Compilation Failed',
                style: TextStyle(
                  color:
                      success ? AppTheme.successColor : AppTheme.errorColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        // Errors
        if (errors.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Errors (${errors.length})',
            style: TextStyle(
              color: AppTheme.errorColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ...errors.map<Widget>((e) {
            final msg = e is String ? e : (e['message'] ?? '$e');
            final line = e is Map ? e['line'] : null;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: InkWell(
                onTap: line != null ? () => _navigateToLine(line as int) : null,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.alertCircle,
                        size: 12, color: AppTheme.errorColor),
                    const SizedBox(width: 6),
                    if (line != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.errorColor.withAlpha(20),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'L$line',
                          style: TextStyle(
                            color: AppTheme.errorColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'JetBrains Mono',
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        msg.toString(),
                        style: TextStyle(
                          color: AppTheme.errorColor.withAlpha(200),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
        // Warnings
        if (warnings.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Warnings (${warnings.length})',
            style: TextStyle(
              color: AppTheme.neonOrange,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ...warnings.map<Widget>((w) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.alertTriangle,
                      size: 12, color: AppTheme.neonOrange),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      w is String ? w : (w['message'] ?? '$w'),
                      style: TextStyle(
                        color: AppTheme.neonOrange.withAlpha(180),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  // ─── Status Bar ───

  Widget _buildStatusBar() {
    final lines = _currentCode.split('\n');
    final fnCount = (_structure?['functions'] as List?)?.length ?? 0;
    final varCount = (_structure?['variables'] as List?)?.length ?? 0;
    final evCount = (_structure?['events'] as List?)?.length ?? 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.glassBg,
        border: Border(top: BorderSide(color: AppTheme.glassBorder)),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isEditing
                  ? AppTheme.neonOrange
                  : (_compileResult?['success'] == true
                      ? AppTheme.successColor
                      : AppTheme.neonGreen.withAlpha(140)),
              boxShadow: _compileResult?['success'] == true
                  ? [
                      BoxShadow(
                        color: AppTheme.successColor.withAlpha(100),
                        blurRadius: 6,
                      )
                    ]
                  : null,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Solidity',
            style: TextStyle(
              color: AppTheme.textTertiary,
              fontSize: 10,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${lines.length} lines',
            style: TextStyle(
              color: AppTheme.textTertiary,
              fontSize: 10,
            ),
          ),
          if (fnCount > 0 || varCount > 0 || evCount > 0) ...[
            const SizedBox(width: 12),
            Text(
              '${fnCount}fn · ${varCount}var · ${evCount}ev',
              style: TextStyle(
                color: AppTheme.textTertiary,
                fontSize: 10,
              ),
            ),
          ],
          if (_isModified) ...[
            const Spacer(),
            Text(
              'Modified',
              style: TextStyle(
                color: AppTheme.neonOrange,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

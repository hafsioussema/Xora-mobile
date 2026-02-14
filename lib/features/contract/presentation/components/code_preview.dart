import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';

class CodePreview extends StatefulWidget {
  final String code;
  final String? contractName;
  final int? iterations;
  final ValueChanged<String>? onCodeChanged;

  const CodePreview({
    super.key,
    required this.code,
    this.contractName,
    this.iterations,
    this.onCodeChanged,
  });

  @override
  State<CodePreview> createState() => _CodePreviewState();
}

class _CodePreviewState extends State<CodePreview> {
  bool _copied = false;
  bool _expanded = true;
  bool _isEditing = false;
  bool _isModified = false;
  late TextEditingController _editController;
  late FocusNode _editFocusNode;

  @override
  void initState() {
    super.initState();
    _editController = TextEditingController(text: widget.code);
    _editFocusNode = FocusNode();
  }

  @override
  void didUpdateWidget(CodePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code && !_isEditing) {
      _editController.text = widget.code;
      _isModified = false;
    }
  }

  @override
  void dispose() {
    _editController.dispose();
    _editFocusNode.dispose();
    super.dispose();
  }

  String get _currentCode => _isEditing ? _editController.text : widget.code;

  void _copyCode() async {
    await Clipboard.setData(ClipboardData(text: _currentCode));
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Code copied to clipboard!'),
        duration: Duration(seconds: 1),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _startEditing() {
    setState(() {
      _isEditing = true;
      _editController.text = widget.code;
      _isModified = false;
    });
    Future.delayed(const Duration(milliseconds: 100), () {
      _editFocusNode.requestFocus();
    });
  }

  void _saveEditing() {
    setState(() {
      _isEditing = false;
      _isModified = false;
    });
    widget.onCodeChanged?.call(_editController.text);
  }

  void _cancelEditing() {
    setState(() {
      _isEditing = false;
      _editController.text = widget.code;
      _isModified = false;
    });
  }

  // ── Solidity syntax highlighting ──
  TextSpan _highlightLine(String line) {
    final keywords = RegExp(
      r'\b(pragma|solidity|contract|function|returns?|public|private|internal|external|view|pure|payable|memory|storage|calldata|mapping|address|uint256|uint8|int256|bool|string|bytes|bytes32|event|emit|modifier|require|revert|assert|if|else|for|while|import|struct|enum|constructor|abstract|interface|library|override|virtual|indexed|constant|immutable|error|unchecked|assembly|try|catch|delete|new|using|do|break|continue)\b',
    );
    final types = RegExp(r'\b(true|false|msg\.sender|msg\.value|block\.timestamp|block\.number|address\(0\)|this|super)\b');
    final comments = RegExp(r'(//.*$|/\*.*?\*/)');
    final strings = RegExp(r'"[^"]*"');
    final numbers = RegExp(r'\b\d+(?:_\d+)*\b');
    final decorators = RegExp(r'@\w+');

    // Full-line comment
    if (line.trimLeft().startsWith('//') || line.trimLeft().startsWith('*') || line.trimLeft().startsWith('/**')) {
      return TextSpan(
        text: line,
        style: const TextStyle(
          fontFamily: 'JetBrainsMono',
          fontSize: 12,
          height: 1.6,
          color: Color(0xFF6A9955),
        ),
      );
    }

    int lastEnd = 0;
    final spans = <TextSpan>[];
    final allMatches = <_MatchInfo>[];

    for (final m in strings.allMatches(line)) {
      allMatches.add(_MatchInfo(m.start, m.end, const Color(0xFFCE9178)));
    }
    for (final m in decorators.allMatches(line)) {
      if (!allMatches.any((a) => m.start >= a.start && m.start < a.end)) {
        allMatches.add(_MatchInfo(m.start, m.end, const Color(0xFF61AFEF)));
      }
    }
    for (final m in keywords.allMatches(line)) {
      if (!allMatches.any((a) => m.start >= a.start && m.start < a.end)) {
        allMatches.add(_MatchInfo(m.start, m.end, const Color(0xFF569CD6)));
      }
    }
    for (final m in types.allMatches(line)) {
      if (!allMatches.any((a) => m.start >= a.start && m.start < a.end)) {
        allMatches.add(_MatchInfo(m.start, m.end, const Color(0xFF4EC9B0)));
      }
    }
    for (final m in numbers.allMatches(line)) {
      if (!allMatches.any((a) => m.start >= a.start && m.start < a.end)) {
        allMatches.add(_MatchInfo(m.start, m.end, const Color(0xFFB5CEA8)));
      }
    }
    for (final m in comments.allMatches(line)) {
      allMatches.add(_MatchInfo(m.start, m.end, const Color(0xFF6A9955)));
    }

    allMatches.sort((a, b) => a.start.compareTo(b.start));

    for (final match in allMatches) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: line.substring(lastEnd, match.start),
          style: const TextStyle(color: Color(0xFFD4D4D4)),
        ));
      }
      if (match.start >= lastEnd) {
        spans.add(TextSpan(
          text: line.substring(match.start, match.end),
          style: TextStyle(color: match.color),
        ));
        lastEnd = match.end;
      }
    }

    if (lastEnd < line.length) {
      spans.add(TextSpan(
        text: line.substring(lastEnd),
        style: const TextStyle(color: Color(0xFFD4D4D4)),
      ));
    }

    if (spans.isEmpty) {
      return TextSpan(
        text: line,
        style: const TextStyle(color: Color(0xFFD4D4D4)),
      );
    }

    return TextSpan(children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final lines = _currentCode.split('\n');
    final fileName = widget.contractName != null
        ? '${widget.contractName}.sol'
        : 'Contract.sol';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(fileName),
          if (_expanded)
            _isEditing ? _buildEditArea() : _buildPreviewArea(lines),
          _buildStatusBar(lines),
        ],
      ),
    );
  }

  // ── Header: macOS dots + filename + Edit/Save/Cancel/Copy ──
  Widget _buildHeader(String fileName) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF252535),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
        ),
        border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
      ),
      child: Row(
        children: [
          // macOS dots
          Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.amber, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
          const SizedBox(width: 16),
          // Filename
          Text(fileName, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          if (_isModified) ...[
            const SizedBox(width: 6),
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFFF59E0B),
                shape: BoxShape.circle,
              ),
            ),
          ],
          const Spacer(),
          // Edit / Save+Cancel
          if (_isEditing) ...[
            _headerAction(
              icon: Icons.save_outlined,
              label: 'Save',
              color: Colors.green,
              onTap: _saveEditing,
            ),
            const SizedBox(width: 8),
            _headerAction(
              icon: Icons.close,
              label: 'Cancel',
              color: Colors.red,
              onTap: _cancelEditing,
            ),
          ] else ...[
            _headerAction(
              icon: LucideIcons.edit3,
              label: 'Edit',
              color: const Color(0xFF3B82F6),
              onTap: _startEditing,
            ),
          ],
          const SizedBox(width: 8),
          // Expand/Collapse
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Icon(
              _expanded ? LucideIcons.minimize2 : LucideIcons.maximize2,
              size: 16,
              color: Colors.grey,
            ),
          ),
          const SizedBox(width: 8),
          // Copy
          _headerAction(
            icon: _copied ? Icons.check : Icons.content_copy,
            label: _copied ? 'Copied!' : 'Copy',
            color: _copied ? Colors.green : Colors.grey,
            onTap: _copyCode,
          ),
        ],
      ),
    );
  }

  Widget _headerAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          color: color.withValues(alpha: 0.1),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  // ── Edit Mode: full-screen TextField ──
  Widget _buildEditArea() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 450),
      child: Container(
        padding: const EdgeInsets.all(12),
        child: TextField(
          controller: _editController,
          focusNode: _editFocusNode,
          maxLines: null,
          expands: true,
          style: const TextStyle(
            fontFamily: 'JetBrainsMono',
            fontSize: 13,
            height: 1.6,
            color: Color(0xFFD4D4D4),
          ),
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 1.5),
            ),
            filled: true,
            fillColor: const Color(0xFF1A1A2A),
            contentPadding: const EdgeInsets.all(12),
            hintText: 'Edit your Solidity code...',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.2)),
          ),
          cursorColor: AppTheme.neonCyan,
          onChanged: (value) {
            setState(() {
              _isModified = value != widget.code;
            });
          },
        ),
      ),
    );
  }

  // ── Preview Mode: syntax-highlighted read-only view ──
  Widget _buildPreviewArea(List<String> lines) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 400),
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Line numbers
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                color: const Color(0xFF1A1A2A),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(
                    lines.length,
                    (i) => SizedBox(
                      height: 19.2,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontFamily: 'JetBrainsMono',
                          fontSize: 12,
                          height: 1.6,
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Highlighted code
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: lines.map((line) {
                    return SizedBox(
                      height: 19.2,
                      child: RichText(text: _highlightLine(line)),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Status Bar ──
  Widget _buildStatusBar(List<String> lines) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF252535),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
      ),
      child: Row(
        children: [
          const Text('Solidity 0.8.20', style: TextStyle(color: Colors.grey, fontSize: 11)),
          const SizedBox(width: 16),
          const Text('UTF-8', style: TextStyle(color: Colors.grey, fontSize: 11)),
          const SizedBox(width: 16),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _isEditing ? const Color(0xFFF59E0B) : Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                _isEditing ? 'Editing' : 'AI Generated',
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ],
          ),
          if (_isModified) ...[
            const SizedBox(width: 12),
            const Text(
              '● Modified',
              style: TextStyle(color: Color(0xFFF59E0B), fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
          const Spacer(),
          Text('Ln ${lines.length} · ${_currentCode.length} chars',
              style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ],
      ),
    );
  }
}

class _MatchInfo {
  final int start;
  final int end;
  final Color color;
  _MatchInfo(this.start, this.end, this.color);
}

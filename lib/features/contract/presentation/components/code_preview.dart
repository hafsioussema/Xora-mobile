import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';

class CodePreview extends StatefulWidget {
  final String code;
  final String? contractName;
  final int? iterations;

  const CodePreview({
    super.key,
    required this.code,
    this.contractName,
    this.iterations,
  });

  @override
  State<CodePreview> createState() => _CodePreviewState();
}

class _CodePreviewState extends State<CodePreview> {
  bool _copied = false;
  bool _expanded = true;

  void _copyCode() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Code copied!'),
        duration: Duration(seconds: 1),
        backgroundColor: Colors.green,
      ),
    );
  }

  // Basic Solidity syntax highlighting
  TextSpan _highlightLine(String line) {
    final spans = <TextSpan>[];
    final keywords = RegExp(
      r'\b(pragma|solidity|contract|function|returns?|public|private|internal|external|view|pure|payable|memory|storage|calldata|mapping|address|uint256|uint8|int256|bool|string|bytes|bytes32|event|emit|modifier|require|if|else|for|while|import|struct|enum|constructor|abstract|interface|library|override|virtual|indexed|constant|immutable)\b',
    );
    final types = RegExp(r'\b(true|false|msg\.sender|block\.timestamp|address\(0\)|this)\b');
    final comments = RegExp(r'(//.*$|/\*.*?\*/)');
    final strings = RegExp(r'"[^"]*"');
    final numbers = RegExp(r'\b\d+\b');

    // Check if whole line is a comment
    if (line.trimLeft().startsWith('//') || line.trimLeft().startsWith('*') || line.trimLeft().startsWith('/**')) {
      return TextSpan(
        text: line,
        style: const TextStyle(
          fontFamily: 'JetBrainsMono',
          fontSize: 12,
          height: 1.6,
          color: Color(0xFF6A9955), // Green comments
        ),
      );
    }

    int lastEnd = 0;

    // Simple approach: colorize strings, keywords, types, numbers
    final allMatches = <_MatchInfo>[];

    for (final m in strings.allMatches(line)) {
      allMatches.add(_MatchInfo(m.start, m.end, const Color(0xFFCE9178))); // Orange strings
    }
    for (final m in keywords.allMatches(line)) {
      if (!allMatches.any((a) => m.start >= a.start && m.start < a.end)) {
        allMatches.add(_MatchInfo(m.start, m.end, const Color(0xFF569CD6))); // Blue keywords
      }
    }
    for (final m in types.allMatches(line)) {
      if (!allMatches.any((a) => m.start >= a.start && m.start < a.end)) {
        allMatches.add(_MatchInfo(m.start, m.end, const Color(0xFF4EC9B0))); // Teal types
      }
    }
    for (final m in numbers.allMatches(line)) {
      if (!allMatches.any((a) => m.start >= a.start && m.start < a.end)) {
        allMatches.add(_MatchInfo(m.start, m.end, const Color(0xFFB5CEA8))); // Green numbers
      }
    }
    for (final m in comments.allMatches(line)) {
      allMatches.add(_MatchInfo(m.start, m.end, const Color(0xFF6A9955))); // Green comments
    }

    allMatches.sort((a, b) => a.start.compareTo(b.start));

    for (final match in allMatches) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: line.substring(lastEnd, match.start),
          style: const TextStyle(color: Color(0xFFD4D4D4)),
        ));
      }
      spans.add(TextSpan(
        text: line.substring(match.start, match.end),
        style: TextStyle(color: match.color),
      ));
      lastEnd = match.end;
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
    final lines = widget.code.split('\n');
    final fileName = widget.contractName != null ? '${widget.contractName}.sol' : 'Contract.sol';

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
          // ── Header: macOS dots + filename + actions ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF252535),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05))),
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
                const Spacer(),
                // Toggle expand
                GestureDetector(
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Icon(
                    _expanded ? LucideIcons.minimize2 : LucideIcons.maximize2,
                    size: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(width: 12),
                // Copy button
                GestureDetector(
                  onTap: _copyCode,
                  child: Row(
                    children: [
                      Icon(
                        _copied ? Icons.check : Icons.content_copy,
                        size: 16,
                        color: _copied ? Colors.green : Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _copied ? 'Copied!' : 'Copy',
                        style: TextStyle(
                          color: _copied ? Colors.green : Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Code with line numbers ──
          if (_expanded)
            ConstrainedBox(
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
                              height: 19.2, // matches line height 1.6 * 12
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontFamily: 'JetBrainsMono',
                                  fontSize: 12,
                                  height: 1.6,
                                  color: Colors.white.withOpacity(0.25),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Code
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
            ),

          // ── Status bar ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF252535),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
              border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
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
                      decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 4),
                    const Text('AI Generated', style: TextStyle(color: Colors.grey, fontSize: 11)),
                  ],
                ),
                const Spacer(),
                Text('Lines: ${lines.length}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ),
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

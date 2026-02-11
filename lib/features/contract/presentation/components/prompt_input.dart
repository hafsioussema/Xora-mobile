import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';

class PromptInput extends StatefulWidget {
  final Function(String) onSubmit;
  const PromptInput({super.key, required this.onSubmit});

  @override
  State<PromptInput> createState() => _PromptInputState();
}

class _PromptInputState extends State<PromptInput> {
  final TextEditingController _controller = TextEditingController();
  bool _isValidating = false;
  double _confidence = 0.0;

  void _validate() async {
    setState(() => _isValidating = true);
    await Future.delayed(1.5.seconds);
    setState(() {
      _isValidating = false;
      _confidence = 0.97;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 150,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (_) => setState(() {}),
                  controller: _controller,
                  maxLines: null,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Describe your smart contract (e.g. Create a DAO token...)',
                    hintStyle: TextStyle(color: Colors.white30),
                    border: InputBorder.none,
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_controller.text.length}/500',
                    style: const TextStyle(color: Colors.white30, fontSize: 12),
                  ),
                  if (_confidence > 0)
                    Row(
                      children: [
                        const Icon(LucideIcons.checkCircle, color: AppTheme.neonGreen, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          '${(_confidence * 100).toInt()}% Confidence',
                          style: const TextStyle(color: AppTheme.neonGreen, fontSize: 12),
                        ),
                      ],
                    ).animate().fadeIn(),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_confidence > 0)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => widget.onSubmit(_controller.text),
              icon: const Icon(LucideIcons.sparkles, size: 16),
              label: const Text('Generate Contract'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.neonCyan.withOpacity(0.2),
                foregroundColor: AppTheme.neonCyan,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: AppTheme.neonCyan.withOpacity(0.5)),
                ),
              ),
            ),
          ).animate().fadeIn().slideY(begin: 0.2, end: 0)
        else
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isValidating || _controller.text.isEmpty ? null : _validate,
              icon: _isValidating 
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) 
                  : const Icon(LucideIcons.scanLine, size: 16),
              label: Text(_isValidating ? 'Thinking...' : 'Validate Intent'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.1),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
      ],
    );
  }
}

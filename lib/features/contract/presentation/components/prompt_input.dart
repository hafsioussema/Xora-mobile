import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:promptchain_mobile/models/analysis_response_model.dart';
import 'package:promptchain_mobile/services/api_service.dart';

class PromptInput extends StatefulWidget {
  final Function(String) onSubmit;
  final Function(String)? onAnalyze;
  final Function(String, String)? onReanalyze;
  final AnalysisResponse? analysisResult;
  final bool isAnalyzing;
  
  const PromptInput({
    super.key,
    required this.onSubmit,
    this.onAnalyze,
    this.onReanalyze,
    this.analysisResult,
    this.isAnalyzing = false,
  });

  @override
  State<PromptInput> createState() => _PromptInputState();
}

class _PromptInputState extends State<PromptInput> {
  final TextEditingController _controller = TextEditingController();
  
  // AI Summary Editor states
  bool _editingSummary = false;
  late TextEditingController _summaryController;

  @override
  void initState() {
    super.initState();
    _summaryController = TextEditingController();
    _syncSummaryWithAnalysis();
  }

  @override
  void didUpdateWidget(PromptInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSummaryWithAnalysis();
  }

  void _syncSummaryWithAnalysis() {
    if (widget.analysisResult != null) {
      _summaryController.text = widget.analysisResult!.summary;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _summaryController.dispose();
    super.dispose();
  }

  void _validate() {
    if (_controller.text.trim().isEmpty) return;
    
    // Call parent handler for validation
    if (widget.onAnalyze != null) {
      widget.onAnalyze!(_controller.text);
    }
  }

  void _handleDoneEditing() {
    // Re-analyze with modified summary
    if (widget.onReanalyze != null) {
      widget.onReanalyze!(_controller.text, _summaryController.text);
    }
    setState(() => _editingSummary = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Input section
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
                  if (widget.analysisResult != null)
                    Row(
                      children: [
                        const Icon(LucideIcons.checkCircle, color: AppTheme.neonGreen, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          '${widget.analysisResult!.confidenceScore}% Confidence',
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
        
        // Analysis result with editable summary
        if (widget.analysisResult != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.neonCyan.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.neonCyan.withOpacity(0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with Edit button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'AI SUMMARY',
                      style: TextStyle(
                        color: AppTheme.neonCyan,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        if (_editingSummary) {
                          _handleDoneEditing();
                        } else {
                          setState(() => _editingSummary = true);
                        }
                      },
                      icon: Icon(
                        _editingSummary ? LucideIcons.check : LucideIcons.edit2,
                        size: 14,
                      ),
                      label: Text(_editingSummary ? 'Done' : 'Edit'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.neonCyan.withOpacity(0.1),
                        foregroundColor: AppTheme.neonCyan,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                          side: BorderSide(
                            color: AppTheme.neonCyan.withOpacity(0.3),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Summary display or edit
                if (_editingSummary)
                  TextField(
                    controller: _summaryController,
                    maxLines: 4,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppTheme.neonCyan,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppTheme.neonCyan.withOpacity(0.3),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: AppTheme.neonCyan,
                        ),
                      ),
                    ),
                  )
                else
                  Text(
                    _summaryController.text,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                const SizedBox(height: 12),
                
                // Detected type and features
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Detected Type',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.analysisResult!.detectedType,
                          style: const TextStyle(
                            color: AppTheme.neonCyan,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: widget.analysisResult!.features
                            .map((f) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.neonCyan.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppTheme.neonCyan.withOpacity(0.3),
                                ),
                              ),
                              child: Text(
                                f,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ))
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        
        // Action buttons
        if (widget.analysisResult != null)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => widget.onSubmit(_controller.text),
              icon: const Icon(LucideIcons.sparkles, size: 16),
              label: const Text('Confirm & Generate'),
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
              onPressed: widget.isAnalyzing || _controller.text.isEmpty ? null : _validate,
              icon: widget.isAnalyzing 
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) 
                  : const Icon(LucideIcons.scanLine, size: 16),
              label: Text(widget.isAnalyzing ? 'Analyzing...' : 'Validate Intent'),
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

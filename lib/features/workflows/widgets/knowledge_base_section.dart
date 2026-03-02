import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/glass_card.dart';
import '../providers/knowledge_base_provider.dart';
import '../models/knowledge_base_model.dart';

class KnowledgeBaseSection extends ConsumerWidget {
  final String workflowId;

  const KnowledgeBaseSection({Key? key, required this.workflowId}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kbState = ref.watch(knowledgeBaseProvider(workflowId));

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, ref),
          const SizedBox(height: 16),
          kbState.when(
            data: (kb) => _buildFilesList(context, ref, kb),
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: AppTheme.neonCyan),
              ),
            ),
            error: (err, _) => _buildErrorState(err.toString()),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'KNOWLEDGE BASE',
              style: GoogleFonts.jetBrainsMono(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Documents used for RAG context.',
              style: TextStyle(color: AppTheme.textTertiary, fontSize: 10),
            ),
          ],
        ),
        _buildUploadButton(context, ref),
      ],
    );
  }

  Widget _buildUploadButton(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => _pickAndUploadFile(context, ref),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.neonCyan.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.neonCyan.withOpacity(0.3)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.upload, color: AppTheme.neonCyan, size: 14),
            SizedBox(width: 4),
            Text(
              'Upload',
              style: TextStyle(color: AppTheme.neonCyan, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUploadFile(BuildContext context, WidgetRef ref) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'md'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Uploading document...'), duration: Duration(seconds: 2)),
        );

        await ref.read(knowledgeBaseProvider(workflowId).notifier).uploadFile(file);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document uploaded successfully')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    }
  }

  Widget _buildFilesList(BuildContext context, WidgetRef ref, KnowledgeBaseModel? kb) {
    if (kb == null || kb.files.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              Icon(LucideIcons.fileQuestion, color: AppTheme.textTertiary.withOpacity(0.3), size: 32),
              const SizedBox(height: 8),
              Text(
                'No documents added yet',
                style: TextStyle(color: AppTheme.textTertiary, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        const Divider(color: AppTheme.glassBorder, height: 1),
        const SizedBox(height: 8),
        ...kb.files.map((file) => _buildFileRow(context, ref, file)).toList(),
      ],
    );
  }

  Widget _buildFileRow(BuildContext context, WidgetRef ref, KBFileModel file) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.glassBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(LucideIcons.fileText, color: AppTheme.neonCyan, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.originalname,
                  style: GoogleFonts.inter(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${(file.size / 1024).toStringAsFixed(1)} KB • ${_formatDate(file.createdAt)}',
                  style: TextStyle(color: AppTheme.textTertiary, fontSize: 10),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.trash2, color: AppTheme.errorColor, size: 18),
            onPressed: () => _showDeleteConfirmation(context, ref, file),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, WidgetRef ref, KBFileModel file) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.backgroundDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.glassBorder),
        ),
        title: const Text('Delete Document', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text('Are you sure you want to delete "${file.originalname}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL', style: TextStyle(color: AppTheme.textTertiary)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(knowledgeBaseProvider(workflowId).notifier).deleteFile(file.id);
            },
            child: const Text('DELETE', style: TextStyle(color: AppTheme.errorColor)),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(LucideIcons.alertCircle, color: AppTheme.errorColor, size: 24),
            const SizedBox(height: 8),
            Text(
              'Error loading knowledge base',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

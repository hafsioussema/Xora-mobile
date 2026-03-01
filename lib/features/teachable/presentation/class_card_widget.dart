import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/glass_card.dart';
import '../models/teachable_class.dart';

/// A card widget representing a single classification class.
class ClassCardWidget extends StatelessWidget {
  final TeachableClass teachableClass;
  final int index;
  final bool isRecording;
  final bool isModelReady;
  final double? prediction;
  final bool isPredicting;
  final VoidCallback onCapture;
  final VoidCallback onStartRecording;
  final VoidCallback onStopRecording;
  final VoidCallback onUpload;
  final void Function(int index) onRemoveSample;
  final VoidCallback onDelete;
  final void Function(String name) onNameChanged;

  const ClassCardWidget({
    Key? key,
    required this.teachableClass,
    required this.index,
    required this.isRecording,
    required this.isModelReady,
    this.prediction,
    required this.isPredicting,
    required this.onCapture,
    required this.onStartRecording,
    required this.onStopRecording,
    required this.onUpload,
    required this.onRemoveSample,
    required this.onDelete,
    required this.onNameChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: name + actions
          Row(
            children: [
              // Color dot
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _classColor(index),
                      _classColor(index).withOpacity(0.5),
                    ],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _classColor(index).withOpacity(0.4),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Editable name
              Expanded(
                child: TextField(
                  controller: TextEditingController(text: teachableClass.name)
                    ..selection = TextSelection.fromPosition(
                      TextPosition(offset: teachableClass.name.length),
                    ),
                  onChanged: onNameChanged,
                  style: GoogleFonts.inter(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),

              // Delete class
              GestureDetector(
                onTap: onDelete,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.neonMagenta.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppTheme.neonMagenta.withOpacity(0.2),
                    ),
                  ),
                  child: const Icon(Icons.delete_outline,
                      color: AppTheme.neonMagenta, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Sample count
          Text(
            '${teachableClass.sampleCount} image samples collected',
            style: GoogleFonts.inter(
              color: AppTheme.textTertiary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),

          // Action buttons
          Row(
            children: [
              // Hold to Record
              Expanded(
                child: GestureDetector(
                  onLongPressStart: (_) {
                    if (isModelReady) onStartRecording();
                  },
                  onLongPressEnd: (_) => onStopRecording(),
                  onTap: () {
                    if (isModelReady) onCapture();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isRecording
                          ? AppTheme.neonPurple.withOpacity(0.3)
                          : AppTheme.neonPurple.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isRecording
                            ? AppTheme.neonPurple
                            : AppTheme.neonPurple.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isRecording ? Icons.fiber_manual_record : Icons.camera_alt,
                          color: isRecording
                              ? AppTheme.neonMagenta
                              : AppTheme.neonPurple.withOpacity(0.8),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isRecording ? 'Recording...' : 'Hold to Record',
                          style: GoogleFonts.inter(
                            color: isRecording
                                ? Colors.white
                                : AppTheme.neonPurple.withOpacity(0.9),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Upload
              GestureDetector(
                onTap: isModelReady ? onUpload : null,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.neonPurple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppTheme.neonPurple.withOpacity(0.3),
                    ),
                  ),
                  child: Icon(Icons.photo_library,
                      color: AppTheme.neonPurple.withOpacity(0.8), size: 18),
                ),
              ),
            ],
          ),

          // Sample thumbnails grid
          if (teachableClass.samplePaths.isNotEmpty) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 64,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: teachableClass.samplePaths.length,
                itemBuilder: (context, idx) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(teachableClass.samplePaths[idx]),
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 60,
                              height: 60,
                              color: AppTheme.bgSecondary,
                              child: const Icon(Icons.broken_image,
                                  color: AppTheme.textTertiary, size: 20),
                            ),
                          ),
                        ),
                        Positioned(
                          top: -2,
                          right: -2,
                          child: GestureDetector(
                            onTap: () => onRemoveSample(idx),
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: AppTheme.neonMagenta,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.5),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.close,
                                  color: Colors.white, size: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],

          // Live prediction bar for this class
          if (isPredicting && prediction != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  '${(prediction! * 100).toStringAsFixed(0)}%',
                  style: GoogleFonts.jetBrainsMono(
                    color: _classColor(index),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: prediction!,
                      backgroundColor: Colors.white.withOpacity(0.06),
                      valueColor:
                          AlwaysStoppedAnimation<Color>(_classColor(index)),
                      minHeight: 6,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Color _classColor(int index) {
    const colors = [
      AppTheme.neonCyan,
      AppTheme.neonPurple,
      AppTheme.neonMagenta,
      AppTheme.neonGreen,
      AppTheme.neonOrange,
      AppTheme.neonBlue,
    ];
    return colors[index % colors.length];
  }
}

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_drawing_board/flutter_drawing_board.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_drawing_board/paint_extension.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/animated_background.dart';
import '../../../widgets/buy_coins_sheet.dart';
import '../../../widgets/glass_button.dart';
import '../../../widgets/glass_card.dart';
import '../models/workflow_model.dart';
import '../repositories/workflow_repository.dart';
import '../widgets/workflow_preview_widget.dart';
import 'workflow_creation_result_screen.dart';

class ScreenshotSketchWorkflowScreen extends StatefulWidget {
  const ScreenshotSketchWorkflowScreen({super.key});

  @override
  State<ScreenshotSketchWorkflowScreen> createState() =>
      _ScreenshotSketchWorkflowScreenState();
}

class _ScreenshotSketchWorkflowScreenState
    extends State<ScreenshotSketchWorkflowScreen> {
  final WorkflowRepository _repository = WorkflowRepository();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _inlineTextController = TextEditingController();
  final FocusNode _inlineTextFocusNode = FocusNode();
  final DrawingController _drawingController = DrawingController();
  final GlobalKey _sketchRepaintKey = GlobalKey();

  _ArrowContent? _currentArrow;
  final List<_TextLabel> _textLabels = [];
  int? _selectedTextLabelId;
  int? _editingTextLabelId;
  int _nextTextLabelId = 1;
  bool _skipNextTextPlacement = false;

  String _mode = 'screenshot';
  File? _uploadedImage;

  bool _isAnalyzing = false;
  bool _isCreating = false;
  String? _error;

  int? _estimatedPct;
  int? _currentBalance;

  Map<String, dynamic>? _analysis;
  Map<String, dynamic>? _generatedWorkflow;
  List<String> _detectedServices = const [];

  _SketchTool _activeTool = _SketchTool.pen;
  _ArrowHeadStyle _arrowHeadStyle = _ArrowHeadStyle.open;

  Color _selectedColor = Colors.black;
  double _strokeWidth = 4;
  double _eraserWidth = 18;
  double _textFontSize = 20;

  _TextLabel? get _selectedTextLabel {
    if (_selectedTextLabelId == null) return null;
    for (final label in _textLabels) {
      if (label.id == _selectedTextLabelId) return label;
    }
    return null;
  }

  _TextLabel? get _editingTextLabel {
    if (_editingTextLabelId == null) return null;
    for (final label in _textLabels) {
      if (label.id == _editingTextLabelId) return label;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _applyToolConfig();
  }

  @override
  void dispose() {
    _notesController.dispose();
    _inlineTextController.dispose();
    _inlineTextFocusNode.dispose();
    _drawingController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return;

    final path = result.files.first.path;
    if (path == null) return;

    setState(() {
      _uploadedImage = File(path);
      _analysis = null;
      _generatedWorkflow = null;
      _detectedServices = const [];
      _error = null;
    });

    await _estimate();
  }

  Future<void> _estimate() async {
    try {
      final feature =
          _mode == 'screenshot' ? 'screenshot-analysis' : 'sketch-analysis';
      final signal = _mode == 'screenshot'
          ? (_uploadedImage?.path.split('/').last ?? 'screenshot')
          : 'sketch';

      final estimate = await _repository.estimatePricing(
        feature: feature,
        signal: signal,
      );

      if (!mounted) return;
      setState(() {
        _estimatedPct = (estimate['estimatedPct'] as num?)?.toInt();
        _currentBalance = (estimate['currentBalance'] as num?)?.toInt();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _estimatedPct = null;
      });
    }
  }

  void _applyToolConfig() {
    switch (_activeTool) {
      case _SketchTool.pen:
        _drawingController.setPaintContent(SimpleLine());
        _drawingController.setStyle(
          color: _selectedColor,
          strokeWidth: _strokeWidth,
          style: PaintingStyle.stroke,
        );
        break;
      case _SketchTool.brush:
        _drawingController.setPaintContent(SmoothLine());
        _drawingController.setStyle(
          color: _selectedColor,
          strokeWidth: _strokeWidth,
          style: PaintingStyle.stroke,
        );
        break;
      case _SketchTool.straightLine:
        _drawingController.setPaintContent(StraightLine());
        _drawingController.setStyle(
          color: _selectedColor,
          strokeWidth: _strokeWidth,
          style: PaintingStyle.stroke,
        );
        break;
      case _SketchTool.rectangle:
        _drawingController.setPaintContent(Rectangle());
        _drawingController.setStyle(
          color: _selectedColor,
          strokeWidth: _strokeWidth,
          style: PaintingStyle.stroke,
        );
        break;
      case _SketchTool.circle:
        _drawingController.setPaintContent(Circle());
        _drawingController.setStyle(
          color: _selectedColor,
          strokeWidth: _strokeWidth,
          style: PaintingStyle.stroke,
        );
        break;
      case _SketchTool.arrow:
        _drawingController.setPaintContent(
          _ArrowContent(arrowHeadStyle: _arrowHeadStyle),
        );
        _drawingController.setStyle(
          color: _selectedColor,
          strokeWidth: _strokeWidth,
          style: PaintingStyle.stroke,
        );
        break;
      case _SketchTool.text:
        _drawingController.setPaintContent(EmptyContent());
        _drawingController.setStyle(
          color: _selectedColor,
          strokeWidth: 1,
          style: PaintingStyle.fill,
        );
        break;
      case _SketchTool.eraser:
        _drawingController.setPaintContent(Eraser());
        _drawingController.setStyle(strokeWidth: _eraserWidth);
        break;
    }
  }

  void _selectTool(_SketchTool tool) {
    if (_activeTool == tool) return;

    setState(() {
      _activeTool = tool;
      _currentArrow = null;
      if (tool != _SketchTool.text) {
        _selectedTextLabelId = null;
        _editingTextLabelId = null;
      }
    });

    if (tool != _SketchTool.text) {
      _inlineTextFocusNode.unfocus();
    }

    _applyToolConfig();
  }

  void _setColor(Color color) {
    setState(() {
      _selectedColor = color;

      final selectedLabel = _selectedTextLabel;
      if (_activeTool == _SketchTool.text && selectedLabel != null) {
        selectedLabel.colorValue = color.toARGB32();
      }
    });

    if (_activeTool != _SketchTool.text) {
      _drawingController.setStyle(color: color);
    }
  }

  void _setSize(double value) {
    setState(() {
      if (_activeTool == _SketchTool.eraser) {
        _eraserWidth = value;
      } else if (_activeTool == _SketchTool.text) {
        _textFontSize = value;
        final selectedLabel = _selectedTextLabel;
        if (selectedLabel != null) {
          selectedLabel.fontSize = value;
        }
      } else {
        _strokeWidth = value;
      }
    });

    if (_activeTool == _SketchTool.eraser) {
      _drawingController.setStyle(strokeWidth: _eraserWidth);
      return;
    }

    if (_activeTool != _SketchTool.text) {
      _drawingController.setStyle(strokeWidth: _strokeWidth);
    }
  }

  void _setArrowHeadStyle(_ArrowHeadStyle style) {
    setState(() {
      _arrowHeadStyle = style;
    });

    if (_activeTool == _SketchTool.arrow) {
      _drawingController.setPaintContent(
        _ArrowContent(arrowHeadStyle: _arrowHeadStyle),
      );
      _drawingController.setStyle(
        color: _selectedColor,
        strokeWidth: _strokeWidth,
      );
    }
  }

  void _startInlineTextEdit(_TextLabel label, {bool focus = true}) {
    setState(() {
      _activeTool = _SketchTool.text;
      _selectedTextLabelId = label.id;
      _editingTextLabelId = label.id;
      _selectedColor = Color(label.colorValue);
      _textFontSize = label.fontSize;
      _inlineTextController.text = label.text;
      _inlineTextController.selection = TextSelection.fromPosition(
        TextPosition(offset: _inlineTextController.text.length),
      );
    });

    _applyToolConfig();

    if (focus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _inlineTextFocusNode.requestFocus();
      });
    }
  }

  void _stopInlineTextEdit() {
    final editing = _editingTextLabel;

    setState(() {
      if (editing != null && editing.text.trim().isEmpty) {
        _textLabels.removeWhere((label) => label.id == editing.id);
        if (_selectedTextLabelId == editing.id) {
          _selectedTextLabelId = null;
        }
      }
      _editingTextLabelId = null;
    });

    _inlineTextFocusNode.unfocus();
  }

  void _updateInlineTextEdit(String value) {
    final editing = _editingTextLabel;
    if (editing == null) return;

    setState(() {
      editing.text = value;
    });
  }

  void _handleSketchPointerDown(PointerDownEvent event) {
    if (_activeTool == _SketchTool.arrow) {
      _currentArrow = _ArrowContent(arrowHeadStyle: _arrowHeadStyle)
        ..paint = _drawingController.drawConfig.value.paint.copyWith();
      _currentArrow!.startDraw(event.localPosition);
      return;
    }

    if (_activeTool == _SketchTool.text && _editingTextLabelId != null) {
      _skipNextTextPlacement = true;
      _stopInlineTextEdit();
      return;
    }
  }

  void _handleSketchPointerMove(PointerMoveEvent event) {
    if (_activeTool == _SketchTool.arrow && _currentArrow != null) {
      _currentArrow!.drawing(event.localPosition);
    }
  }

  void _handleSketchPointerUp(PointerUpEvent event) {
    if (_activeTool == _SketchTool.arrow && _currentArrow != null) {
      _currentArrow!.drawing(event.localPosition);
      _drawingController.addContent(_currentArrow!);
      _currentArrow = null;
      setState(() {});
      return;
    }

    if (_activeTool == _SketchTool.text) {
      if (_skipNextTextPlacement) {
        _skipNextTextPlacement = false;
        return;
      }

      final label = _TextLabel(
        id: _nextTextLabelId++,
        text: '',
        position: event.localPosition,
        colorValue: _selectedColor.toARGB32(),
        fontSize: _textFontSize,
      );

      setState(() {
        _textLabels.add(label);
        _selectedTextLabelId = label.id;
      });

      _startInlineTextEdit(label);
    }
  }

  void _selectTextLabel(_TextLabel label) {
    _skipNextTextPlacement = true;
    _startInlineTextEdit(label);
  }

  void _selectTextLabelForDrag(_TextLabel label) {
    _skipNextTextPlacement = true;

    setState(() {
      _activeTool = _SketchTool.text;
      _selectedTextLabelId = label.id;
      _editingTextLabelId = null;
      _selectedColor = Color(label.colorValue);
      _textFontSize = label.fontSize;
    });

    _inlineTextFocusNode.unfocus();
    _applyToolConfig();
  }

  void _onTextDragUpdate(int labelId, DragUpdateDetails details) {
    _skipNextTextPlacement = true;

    final selected = _selectedTextLabel;
    if (selected == null || selected.id != labelId) return;

    setState(() {
      selected.position = selected.position + details.delta;
    });
  }

  void _deleteSelectedText() {
    if (_selectedTextLabelId == null) return;

    setState(() {
      _textLabels.removeWhere((label) => label.id == _selectedTextLabelId);
      _selectedTextLabelId = null;
      _editingTextLabelId = null;
      _inlineTextController.clear();
    });

    _inlineTextFocusNode.unfocus();
  }

  void _deselectText() {
    _stopInlineTextEdit();

    setState(() {
      _selectedTextLabelId = null;
    });
  }

  void _clearSketchBoard() {
    _drawingController.clear();
    setState(() {
      _currentArrow = null;
      _textLabels.clear();
      _selectedTextLabelId = null;
      _editingTextLabelId = null;
      _inlineTextController.clear();
    });

    _inlineTextFocusNode.unfocus();
  }

  Future<File> _exportSketchToFile() async {
    await Future.delayed(const Duration(milliseconds: 16));

    if (!mounted) {
      throw Exception('Sketch board is not ready yet');
    }

    final renderObject = _sketchRepaintKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw Exception('Could not capture sketch canvas');
    }

    final image = await renderObject.toImage(pixelRatio: 2.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) {
      throw Exception('Could not export sketch image');
    }

    final bytes = data.buffer.asUint8List();
    final directory = await getTemporaryDirectory();
    final file = File(
        '${directory.path}/sketch_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<void> _analyze() async {
    if (_isAnalyzing) return;
    if (_mode == 'screenshot' && _uploadedImage == null) {
      _show('Please upload an image first.');
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _error = null;
      _analysis = null;
      _generatedWorkflow = null;
      _detectedServices = const [];
    });

    try {
      final feature =
          _mode == 'screenshot' ? 'screenshot-analysis' : 'sketch-analysis';
      final estimate = await _repository.estimatePricing(
        feature: feature,
        signal: _mode == 'screenshot'
            ? (_uploadedImage?.path.split('/').last ?? 'screenshot')
            : 'sketch',
      );

      final canAfford = estimate['canAffordMinimum'] == true;
      final estimatedPct = (estimate['estimatedPct'] as num?)?.toInt() ?? 0;
      final currentBalance = (estimate['currentBalance'] as num?)?.toInt() ?? 0;

      setState(() {
        _estimatedPct = estimatedPct;
        _currentBalance = currentBalance;
      });

      if (!canAfford) {
        if (!mounted) return;

        setState(() {
          _error =
              'Insufficient PCT balance: $currentBalance available, ${(estimate['minimumPct'] as num?)?.toInt() ?? estimatedPct} minimum required.';
        });

        await BuyCoinsSheet.show(
          context,
          currentBalance: _currentBalance ?? 0,
          onPurchaseComplete: (amount) => _estimate(),
        );
        return;
      }

      Map<String, dynamic> result;
      if (_mode == 'screenshot') {
        result = await _repository.analyzeScreenshot(
          _uploadedImage!,
          notes: _notesController.text.trim(),
        );
      } else {
        final sketchFile = await _exportSketchToFile();
        result = await _repository.analyzeSketch(
          sketchFile,
          notes: _notesController.text.trim(),
        );
      }

      final workflow = result['workflow'];
      final analysis = result['analysis'];
      if (workflow is! Map<String, dynamic> ||
          analysis is! Map<String, dynamic>) {
        throw Exception('Invalid analysis payload returned by server');
      }

      final services = (result['suggestedIntegrations'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[];

      if (!mounted) return;
      setState(() {
        _analysis = analysis;
        _generatedWorkflow = workflow;
        _detectedServices = services;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  Future<void> _createWorkflow() async {
    if (_generatedWorkflow == null || _analysis == null || _isCreating) return;

    setState(() {
      _isCreating = true;
      _error = null;
    });

    try {
      final response = await _repository.applyScreenshotWorkflow(
        name: _mode == 'screenshot' ? 'Screenshot Workflow' : 'Sketch Workflow',
        analysis: _analysis!,
        workflow: _generatedWorkflow,
      );

      final createdPayload = response['workflow'];
      if (createdPayload is! Map<String, dynamic>) {
        throw Exception('Workflow creation response is invalid');
      }

      final workflow = WorkflowModel.fromJson(createdPayload);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => WorkflowCreationResultScreen(
            workflow: workflow,
            sourceLabel: _mode == 'screenshot' ? 'Screenshot' : 'Sketch',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
        });
      }
    }
  }

  void _show(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedBackground()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 14),
                  _buildModeSwitch(),
                  const SizedBox(height: 12),
                  if (_mode == 'screenshot') _buildScreenshotPicker(),
                  if (_mode == 'sketch') _buildSketchEditor(),
                  const SizedBox(height: 12),
                  _buildNotes(),
                  const SizedBox(height: 10),
                  Text(
                    'Estimated charge: ${_estimatedPct ?? '-'} PCT${_currentBalance != null ? '  |  Balance: $_currentBalance PCT' : ''}',
                    style: const TextStyle(
                        color: AppTheme.textTertiary, fontSize: 11),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: GlassButton(
                          text: _isAnalyzing
                              ? 'Analyzing...'
                              : 'Analyze & Generate',
                          onPressed: _isAnalyzing ? () {} : _analyze,
                        ),
                      ),
                    ],
                  ),
                  if (_generatedWorkflow != null) ...[
                    const SizedBox(height: 14),
                    WorkflowPreviewWidget(
                      workflowJson: _generatedWorkflow,
                      title: 'Generated Preview',
                      height: 290,
                    ),
                    const SizedBox(height: 8),
                    if (_detectedServices.isNotEmpty)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _detectedServices.map((service) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.neonCyan.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: AppTheme.neonCyan
                                      .withValues(alpha: 0.35)),
                            ),
                            child: Text(
                              service,
                              style: const TextStyle(
                                color: AppTheme.neonCyan,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: GlassButton(
                            text:
                                _isCreating ? 'Creating...' : 'Create Workflow',
                            gradient: const LinearGradient(
                              colors: [AppTheme.neonGreen, AppTheme.neonCyan],
                            ),
                            onPressed: _isCreating ? () {} : _createWorkflow,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    GlassCard(
                      padding: const EdgeInsets.all(12),
                      borderColor: AppTheme.errorColor.withValues(alpha: 0.35),
                      backgroundColor:
                          AppTheme.errorColor.withValues(alpha: 0.08),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppTheme.errorColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.glassBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: const Icon(Icons.arrow_back_ios_new,
                color: AppTheme.textSecondary, size: 16),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Screenshot / Sketch',
            style: GoogleFonts.inter(
              color: AppTheme.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModeSwitch() {
    return Row(
      children: [
        Expanded(
          child: _modeButton(
            label: 'Screenshot',
            selected: _mode == 'screenshot',
            onTap: () async {
              setState(() {
                _mode = 'screenshot';
                _analysis = null;
                _generatedWorkflow = null;
              });
              await _estimate();
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _modeButton(
            label: 'Sketch',
            selected: _mode == 'sketch',
            onTap: () async {
              setState(() {
                _mode = 'sketch';
                _analysis = null;
                _generatedWorkflow = null;
              });
              await _estimate();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildScreenshotPicker() {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _uploadedImage == null
                      ? 'No screenshot selected'
                      : _uploadedImage!.path.split('/').last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
              GlassButton(
                text: 'Upload',
                width: 120,
                height: 38,
                onPressed: _pickImage,
              ),
            ],
          ),
          if (_uploadedImage != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                _uploadedImage!,
                height: 240,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSketchEditor() {
    final selectedText = _selectedTextLabel;

    return GlassCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          SizedBox(
            height: 340,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final boardWidth = constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : MediaQuery.of(context).size.width;
                final boardHeight = constraints.maxHeight.isFinite
                    ? constraints.maxHeight
                    : 340.0;

                return RepaintBoundary(
                  key: _sketchRepaintKey,
                  child: Stack(
                    children: [
                      DrawingBoard(
                        controller: _drawingController,
                        boardPanEnabled: false,
                        boardScaleEnabled: false,
                        onPointerDown: _handleSketchPointerDown,
                        onPointerMove: _handleSketchPointerMove,
                        onPointerUp: _handleSketchPointerUp,
                        background: Container(
                          width: boardWidth,
                          height: boardHeight,
                          color: Colors.white,
                        ),
                      ),
                      ..._textLabels.map((label) {
                        final isSelected = label.id == _selectedTextLabelId;
                        final isEditing = label.id == _editingTextLabelId;
                        final editorWidth = math.max(
                          120.0,
                          math.min(
                            260.0,
                            boardWidth - label.position.dx - 8,
                          ),
                        );

                        return Positioned(
                          left: label.position.dx,
                          top: label.position.dy,
                          child: GestureDetector(
                            onTap: () => _selectTextLabel(label),
                            onPanStart: (_) => _selectTextLabelForDrag(label),
                            onPanUpdate: (details) =>
                                _onTextDragUpdate(label.id, details),
                            child: isEditing
                                ? Container(
                                    width: editorWidth,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: AppTheme.neonCyan
                                            .withValues(alpha: 0.9),
                                      ),
                                      color: Colors.white,
                                    ),
                                    child: TextField(
                                      controller: _inlineTextController,
                                      focusNode: _inlineTextFocusNode,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: Color(label.colorValue),
                                        fontSize: label.fontSize,
                                        fontWeight: FontWeight.w600,
                                        height: 1.1,
                                      ),
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 2,
                                          vertical: 2,
                                        ),
                                      ),
                                      onChanged: _updateInlineTextEdit,
                                      onSubmitted: (_) => _stopInlineTextEdit(),
                                      onTapOutside: (_) =>
                                          _stopInlineTextEdit(),
                                    ),
                                  )
                                : Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 2,
                                    ),
                                    decoration: isSelected
                                        ? BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(4),
                                            border: Border.all(
                                              color: AppTheme.neonCyan
                                                  .withValues(alpha: 0.8),
                                            ),
                                            color: AppTheme.neonCyan
                                                .withValues(alpha: 0.1),
                                          )
                                        : null,
                                    child: Text(
                                      label.text,
                                      style: TextStyle(
                                        color: Color(label.colorValue),
                                        fontSize: label.fontSize,
                                        fontWeight: FontWeight.w600,
                                        height: 1.1,
                                      ),
                                    ),
                                  ),
                          ),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SketchToolChip(
                icon: Icons.edit,
                label: 'Pen',
                selected: _activeTool == _SketchTool.pen,
                onTap: () => _selectTool(_SketchTool.pen),
              ),
              _SketchToolChip(
                icon: Icons.brush,
                label: 'Brush',
                selected: _activeTool == _SketchTool.brush,
                onTap: () => _selectTool(_SketchTool.brush),
              ),
              _SketchToolChip(
                icon: Icons.show_chart,
                label: 'Line',
                selected: _activeTool == _SketchTool.straightLine,
                onTap: () => _selectTool(_SketchTool.straightLine),
              ),
              _SketchToolChip(
                icon: Icons.arrow_right_alt,
                label: 'Arrow',
                selected: _activeTool == _SketchTool.arrow,
                onTap: () => _selectTool(_SketchTool.arrow),
              ),
              _SketchToolChip(
                icon: Icons.rectangle_outlined,
                label: 'Rect',
                selected: _activeTool == _SketchTool.rectangle,
                onTap: () => _selectTool(_SketchTool.rectangle),
              ),
              _SketchToolChip(
                icon: Icons.circle_outlined,
                label: 'Circle',
                selected: _activeTool == _SketchTool.circle,
                onTap: () => _selectTool(_SketchTool.circle),
              ),
              _SketchToolChip(
                icon: Icons.text_fields,
                label: 'Text',
                selected: _activeTool == _SketchTool.text,
                onTap: () => _selectTool(_SketchTool.text),
              ),
              _SketchToolChip(
                icon: Icons.cleaning_services,
                label: 'Erase',
                selected: _activeTool == _SketchTool.eraser,
                onTap: () => _selectTool(_SketchTool.eraser),
              ),
            ],
          ),
          if (_activeTool == _SketchTool.arrow) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _ArrowStyleChip(
                  label: 'Open',
                  selected: _arrowHeadStyle == _ArrowHeadStyle.open,
                  onTap: () => _setArrowHeadStyle(_ArrowHeadStyle.open),
                ),
                _ArrowStyleChip(
                  label: 'Filled',
                  selected: _arrowHeadStyle == _ArrowHeadStyle.filled,
                  onTap: () => _setArrowHeadStyle(_ArrowHeadStyle.filled),
                ),
                _ArrowStyleChip(
                  label: 'None',
                  selected: _arrowHeadStyle == _ArrowHeadStyle.none,
                  onTap: () => _setArrowHeadStyle(_ArrowHeadStyle.none),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          _ColorPalette(
            selectedColor: _selectedColor,
            onPick: _setColor,
          ),
          const SizedBox(height: 8),
          _SizeControl(
            label: _activeTool == _SketchTool.eraser
                ? 'Eraser Size'
                : _activeTool == _SketchTool.text
                    ? 'Text Size'
                    : 'Stroke Width',
            value: _activeTool == _SketchTool.eraser
                ? _eraserWidth
                : _activeTool == _SketchTool.text
                    ? _textFontSize
                    : _strokeWidth,
            min: _activeTool == _SketchTool.eraser
                ? 8
                : _activeTool == _SketchTool.text
                    ? 12
                    : 1,
            max: _activeTool == _SketchTool.eraser
                ? 42
                : _activeTool == _SketchTool.text
                    ? 42
                    : 20,
            onChanged: _setSize,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _iconAction(
                icon: Icons.undo,
                onTap: () => _drawingController.undo(),
              ),
              const SizedBox(width: 8),
              _iconAction(
                icon: Icons.redo,
                onTap: () => _drawingController.redo(),
              ),
              const SizedBox(width: 8),
              _iconAction(
                icon: Icons.delete_outline,
                onTap: _clearSketchBoard,
              ),
              if (_activeTool == _SketchTool.text && selectedText != null) ...[
                const SizedBox(width: 8),
                _iconAction(
                  icon: Icons.close,
                  onTap: _deselectText,
                ),
                const SizedBox(width: 8),
                _iconAction(
                  icon: Icons.delete,
                  onTap: _deleteSelectedText,
                ),
              ],
            ],
          ),
          if (_activeTool == _SketchTool.text) ...[
            const SizedBox(height: 8),
            Text(
              selectedText != null
                  ? 'Tap selected text to edit inline. Drag to move it.'
                  : 'Tap on sketch to add text, then type directly on canvas.',
              style: const TextStyle(
                color: AppTheme.textTertiary,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotes() {
    return TextField(
      controller: _notesController,
      maxLines: 3,
      style: const TextStyle(color: AppTheme.textPrimary),
      decoration: InputDecoration(
        labelText: 'Notes (optional)',
        labelStyle: const TextStyle(color: AppTheme.textSecondary),
        hintText:
            'Add extra context to improve detection quality (systems, steps, expectations).',
        hintStyle: const TextStyle(color: AppTheme.textTertiary),
        filled: true,
        fillColor: AppTheme.glassBg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.glassBorder),
        ),
      ),
    );
  }

  Widget _modeButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: selected
              ? AppTheme.neonCyan.withValues(alpha: 0.16)
              : AppTheme.glassBg,
          border: Border.all(
            color: selected ? AppTheme.neonCyan : AppTheme.glassBorder,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppTheme.neonCyan : AppTheme.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _iconAction({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppTheme.glassBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.glassBorder),
        ),
        child: Icon(icon, size: 18, color: AppTheme.textSecondary),
      ),
    );
  }
}

enum _SketchTool {
  pen,
  brush,
  straightLine,
  arrow,
  rectangle,
  circle,
  text,
  eraser,
}

enum _ArrowHeadStyle { open, filled, none }

class _TextLabel {
  final int id;
  String text;
  Offset position;
  int colorValue;
  double fontSize;

  _TextLabel({
    required this.id,
    required this.text,
    required this.position,
    required this.colorValue,
    required this.fontSize,
  });
}

class _SketchToolChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SketchToolChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: selected
              ? AppTheme.neonCyan.withValues(alpha: 0.16)
              : AppTheme.glassBg,
          border: Border.all(
            color: selected ? AppTheme.neonCyan : AppTheme.glassBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? AppTheme.neonCyan : AppTheme.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppTheme.neonCyan : AppTheme.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArrowStyleChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ArrowStyleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: selected
              ? AppTheme.neonPurple.withValues(alpha: 0.16)
              : AppTheme.glassBg,
          border: Border.all(
            color: selected ? AppTheme.neonPurple : AppTheme.glassBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppTheme.neonPurple : AppTheme.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ColorPalette extends StatelessWidget {
  final Color selectedColor;
  final ValueChanged<Color> onPick;

  const _ColorPalette({
    required this.selectedColor,
    required this.onPick,
  });

  static const _colors = <Color>[
    Colors.black,
    Color(0xFF2D7DFF),
    Color(0xFF26A69A),
    Color(0xFFF39C12),
    Color(0xFFE74C3C),
    Color(0xFF8E44AD),
    Color(0xFF6D4C41),
    Colors.white,
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: _colors.map((color) {
        final selected = selectedColor.toARGB32() == color.toARGB32();
        return GestureDetector(
          onTap: () => onPick(color),
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? AppTheme.neonCyan
                    : (color == Colors.white
                        ? AppTheme.glassBorder
                        : Colors.transparent),
                width: selected ? 2 : 1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppTheme.neonCyan.withValues(alpha: 0.45),
                        blurRadius: 8,
                      )
                    ]
                  : null,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _SizeControl extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const _SizeControl({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 84,
          child: Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
            activeColor: AppTheme.neonCyan,
            inactiveColor: AppTheme.glassBorder,
          ),
        ),
        SizedBox(
          width: 32,
          child: Text(
            value.toStringAsFixed(0),
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppTheme.textTertiary,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}

class _ArrowContent extends PaintContent {
  _ArrowContent({this.arrowHeadStyle = _ArrowHeadStyle.open});

  Offset startPoint = Offset.zero;
  Offset endPoint = Offset.zero;
  final _ArrowHeadStyle arrowHeadStyle;

  @override
  String get contentType => '_ArrowContent';

  @override
  void startDraw(Offset startPoint) {
    this.startPoint = startPoint;
    endPoint = startPoint;
  }

  @override
  void drawing(Offset nowPoint) {
    endPoint = nowPoint;
  }

  @override
  void draw(Canvas canvas, Size size, bool deeper) {
    canvas.drawLine(startPoint, endPoint, paint);

    final direction = endPoint - startPoint;
    if (direction.distance < 8 || arrowHeadStyle == _ArrowHeadStyle.none) {
      return;
    }

    final angle = direction.direction;
    const headLength = 16.0;
    const spread = 0.55;

    final p1 = endPoint -
        Offset(
          headLength * math.cos(angle - spread),
          headLength * math.sin(angle - spread),
        );
    final p2 = endPoint -
        Offset(
          headLength * math.cos(angle + spread),
          headLength * math.sin(angle + spread),
        );

    if (arrowHeadStyle == _ArrowHeadStyle.filled) {
      final fillPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = paint.color
        ..isAntiAlias = true;

      final headPath = Path()
        ..moveTo(endPoint.dx, endPoint.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..close();

      canvas.drawPath(headPath, fillPaint);
      return;
    }

    final path = Path()
      ..moveTo(endPoint.dx, endPoint.dy)
      ..lineTo(p1.dx, p1.dy)
      ..moveTo(endPoint.dx, endPoint.dy)
      ..lineTo(p2.dx, p2.dy);

    canvas.drawPath(path, paint);
  }

  @override
  _ArrowContent copy() => _ArrowContent(arrowHeadStyle: arrowHeadStyle);

  @override
  Map<String, dynamic> toContentJson() {
    return {
      'startPoint': startPoint.toJson(),
      'endPoint': endPoint.toJson(),
      'arrowHeadStyle': arrowHeadStyle.name,
      'paint': paint.toJson(),
    };
  }
}

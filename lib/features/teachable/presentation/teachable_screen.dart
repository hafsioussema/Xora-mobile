import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/animated_background.dart';
import '../models/teachable_class.dart';
import 'class_card_widget.dart';

class TeachableScreen extends StatefulWidget {
  const TeachableScreen({Key? key}) : super(key: key);

  @override
  State<TeachableScreen> createState() => _TeachableScreenState();
}

class _TeachableScreenState extends State<TeachableScreen>
    with WidgetsBindingObserver {
  // Camera
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;
  int _selectedCameraIndex = 0;

  // TFLite
  Interpreter? _interpreter;
  bool _isModelLoaded = false;

  // State
  bool _isPredicting = false;
  Timer? _predictTimer;
  Timer? _recordTimer;
  String? _recordingClassId;

  // Classes
  final List<TeachableClass> _classes = [
    TeachableClass(id: 'class0', name: 'Class 1'),
    TeachableClass(id: 'class1', name: 'Class 2'),
  ];

  // Predictions
  Map<String, double> _predictions = {};

  // Image picker
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
    _loadModel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _interpreter?.close();
    _predictTimer?.cancel();
    _recordTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      _cameraController?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  // ─── CAMERA ───────────────────────────────────────────

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;

      // Prefer front camera
      _selectedCameraIndex = _cameras.indexWhere(
        (cam) => cam.lensDirection == CameraLensDirection.front,
      );
      if (_selectedCameraIndex < 0) _selectedCameraIndex = 0;

      _cameraController = CameraController(
        _cameras[_selectedCameraIndex],
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _cameraController!.initialize();
      if (!mounted) return;
      setState(() => _isCameraInitialized = true);
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  // ─── MODEL ────────────────────────────────────────────

  Future<void> _loadModel() async {
    try {
      final modelData = await rootBundle.load('assets/models/mobilenet_v2.tflite');
      _interpreter = Interpreter.fromBuffer(modelData.buffer.asUint8List());
      setState(() => _isModelLoaded = true);
      debugPrint('MobileNet loaded successfully');
    } catch (e) {
      debugPrint('Failed to load model: $e');
    }
  }

  /// Extract feature vector from an image file.
  Float32List? _extractFeatures(File imageFile) {
    if (_interpreter == null) return null;

    try {
      // Decode image
      final bytes = imageFile.readAsBytesSync();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;

      // Resize to 224x224
      final resized = img.copyResize(decoded, width: 224, height: 224);

      // Prepare input: [1, 224, 224, 3] float32 normalized to [0, 1]
      final input = Float32List(1 * 224 * 224 * 3);
      int pixelIndex = 0;
      for (int y = 0; y < 224; y++) {
        for (int x = 0; x < 224; x++) {
          final pixel = resized.getPixel(x, y);
          input[pixelIndex++] = pixel.r / 255.0;
          input[pixelIndex++] = pixel.g / 255.0;
          input[pixelIndex++] = pixel.b / 255.0;
        }
      }

      // Reshape input
      final inputTensor = input.reshape([1, 224, 224, 3]);

      // Run inference — output shape: [1, 1280]
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      final outputSize = outputShape.reduce((a, b) => a * b);
      final output = Float32List(outputSize).reshape(outputShape);

      _interpreter!.run(inputTensor, output);

      // Flatten output
      final features = Float32List(outputSize);
      int idx = 0;
      void flatten(dynamic list) {
        if (list is List) {
          for (var item in list) {
            flatten(item);
          }
        } else {
          features[idx++] = (list as num).toDouble();
        }
      }
      flatten(output);

      return features;
    } catch (e) {
      debugPrint('Feature extraction error: $e');
      return null;
    }
  }

  // ─── CAPTURE & ADD EXAMPLE ────────────────────────────

  Future<void> _captureAndAddExample(String classId) async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    try {
      final xFile = await _cameraController!.takePicture();
      final file = File(xFile.path);
      final features = _extractFeatures(file);

      if (features != null) {
        setState(() {
          final cls = _classes.firstWhere((c) => c.id == classId);
          cls.addSample(xFile.path, features);
        });
      }
    } catch (e) {
      debugPrint('Capture error: $e');
    }
  }

  // ─── HOLD TO RECORD ────────────────────────────────────

  void _startRecording(String classId) {
    _recordingClassId = classId;
    _captureAndAddExample(classId);
    _recordTimer = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => _captureAndAddExample(classId),
    );
    setState(() {});
  }

  void _stopRecording() {
    _recordTimer?.cancel();
    _recordTimer = null;
    _recordingClassId = null;
    setState(() {});
  }

  // ─── UPLOAD IMAGES ─────────────────────────────────────

  Future<void> _uploadImages(String classId) async {
    final picked = await _picker.pickMultiImage(imageQuality: 80);
    if (picked.isEmpty) return;

    for (final xFile in picked) {
      final file = File(xFile.path);
      final features = _extractFeatures(file);
      if (features != null) {
        setState(() {
          final cls = _classes.firstWhere((c) => c.id == classId);
          cls.addSample(xFile.path, features);
        });
      }
    }
  }

  // ─── REMOVE SAMPLE ─────────────────────────────────────

  void _removeSample(String classId, int index) {
    setState(() {
      final cls = _classes.firstWhere((c) => c.id == classId);
      cls.removeSample(index);
    });
  }

  // ─── ADD / REMOVE CLASS ────────────────────────────────

  void _addClass() {
    setState(() {
      _classes.add(TeachableClass(
        id: 'class${_classes.length}',
        name: 'Class ${_classes.length + 1}',
      ));
    });
  }

  void _removeClass(String classId) {
    if (_classes.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You need at least one class.'),
          backgroundColor: AppTheme.neonMagenta,
        ),
      );
      return;
    }

    if (_recordingClassId == classId) _stopRecording();

    setState(() {
      _classes.removeWhere((c) => c.id == classId);
    });
  }

  void _updateClassName(String classId, String name) {
    setState(() {
      final cls = _classes.firstWhere((c) => c.id == classId);
      cls.name = name;
    });
  }

  // ─── KNN PREDICTION ────────────────────────────────────

  /// Cosine similarity between two vectors.
  double _cosineSimilarity(Float32List a, Float32List b) {
    double dot = 0, normA = 0, normB = 0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    if (normA == 0 || normB == 0) return 0;
    return dot / (sqrt(normA) * sqrt(normB));
  }

  /// KNN prediction using cosine similarity.
  Map<String, double> _predictKNN(Float32List queryFeatures) {
    // For each class, compute average cosine similarity to all samples
    final scores = <String, double>{};
    double totalScore = 0;

    for (final cls in _classes) {
      if (cls.featureVectors.isEmpty) {
        scores[cls.id] = 0;
        continue;
      }

      double avgSim = 0;
      for (final fv in cls.featureVectors) {
        avgSim += _cosineSimilarity(queryFeatures, fv);
      }
      avgSim /= cls.featureVectors.length;

      // Convert to a positive score (similarity can be negative)
      final score = max(0.0, avgSim);
      scores[cls.id] = score;
      totalScore += score;
    }

    // Normalize to probabilities
    if (totalScore > 0) {
      for (final key in scores.keys.toList()) {
        scores[key] = scores[key]! / totalScore;
      }
    }

    return scores;
  }

  void _togglePrediction() {
    final totalSamples = _classes.fold<int>(0, (acc, c) => acc + c.sampleCount);
    if (totalSamples == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add some image samples to your classes first!'),
          backgroundColor: AppTheme.neonMagenta,
        ),
      );
      return;
    }

    if (_isPredicting) {
      _predictTimer?.cancel();
      _predictTimer = null;
      setState(() {
        _isPredicting = false;
        _predictions = {};
      });
    } else {
      setState(() => _isPredicting = true);
      _runPredictionLoop();
    }
  }

  void _runPredictionLoop() {
    _predictTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => _predictFrame(),
    );
  }

  Future<void> _predictFrame() async {
    if (!_isPredicting ||
        _cameraController == null ||
        !_cameraController!.value.isInitialized) return;

    try {
      final xFile = await _cameraController!.takePicture();
      final file = File(xFile.path);
      final features = _extractFeatures(file);

      if (features != null && mounted) {
        setState(() {
          _predictions = _predictKNN(features);
        });
      }

      // Cleanup temp file
      try {
        file.deleteSync();
      } catch (_) {}
    } catch (e) {
      debugPrint('Prediction frame error: $e');
    }
  }

  // ─── EXPORT MODEL ──────────────────────────────────────

  Future<void> _exportModel() async {
    final totalSamples = _classes.fold<int>(0, (acc, c) => acc + c.sampleCount);
    if (totalSamples == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No trained model to export.'),
          backgroundColor: AppTheme.neonMagenta,
        ),
      );
      return;
    }

    try {
      final data = <String, dynamic>{
        'classes': _classes.map((c) => {
          'id': c.id,
          'name': c.name,
          'sampleCount': c.sampleCount,
          'featureVectors': c.featureVectors.map((fv) => fv.toList()).toList(),
        }).toList(),
      };

      final jsonStr = const JsonEncoder.withIndent('  ').convert(data);
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/promptchain-teachable-model.json');
      await file.writeAsString(jsonStr);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'PromptChain Teachable Model',
      );
    } catch (e) {
      debugPrint('Export error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: AppTheme.neonMagenta,
          ),
        );
      }
    }
  }

  // ─── UI ────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedBackground()),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),

                        // Camera Preview
                        _buildCameraPreview(),
                        const SizedBox(height: 20),

                        // Training & Prediction
                        _buildTrainingSection(),
                        const SizedBox(height: 20),

                        // Classes
                        ..._classes.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final cls = entry.value;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: ClassCardWidget(
                              teachableClass: cls,
                              index: idx,
                              isRecording: _recordingClassId == cls.id,
                              isModelReady: _isModelLoaded && _isCameraInitialized,
                              prediction: _predictions[cls.id],
                              isPredicting: _isPredicting,
                              onCapture: () => _captureAndAddExample(cls.id),
                              onStartRecording: () => _startRecording(cls.id),
                              onStopRecording: _stopRecording,
                              onUpload: () => _uploadImages(cls.id),
                              onRemoveSample: (index) =>
                                  _removeSample(cls.id, index),
                              onDelete: () => _removeClass(cls.id),
                              onNameChanged: (name) =>
                                  _updateClassName(cls.id, name),
                            ),
                          );
                        }),

                        // Add class button
                        _buildAddClassButton(),
                        const SizedBox(height: 24),

                        // Export
                        _buildExportSection(),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.glassBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.glassBorder),
              ),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: AppTheme.neonCyan, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) =>
                      AppTheme.primaryGradient.createShader(
                    Rect.fromLTWH(0, 0, bounds.width, bounds.height),
                  ),
                  child: Text(
                    'Teachable Machine',
                    style: GoogleFonts.spaceGrotesk(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  'Train a custom AI model on-device',
                  style: GoogleFonts.inter(
                    color: AppTheme.textTertiary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          _buildStatusIndicator(),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator() {
    final isReady = _isModelLoaded && _isCameraInitialized;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: (isReady ? AppTheme.neonGreen : AppTheme.neonOrange)
            .withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isReady ? AppTheme.neonGreen : AppTheme.neonOrange)
              .withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isReady ? AppTheme.neonGreen : AppTheme.neonOrange,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isReady ? 'READY' : 'LOADING',
            style: GoogleFonts.jetBrainsMono(
              color: isReady ? AppTheme.neonGreen : AppTheme.neonOrange,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.videocam, color: AppTheme.neonCyan, size: 18),
              const SizedBox(width: 8),
              Text(
                'Camera Input',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              if (_cameras.length > 1)
                GestureDetector(
                  onTap: () async {
                    _selectedCameraIndex =
                        (_selectedCameraIndex + 1) % _cameras.length;
                    await _cameraController?.dispose();
                    _cameraController = CameraController(
                      _cameras[_selectedCameraIndex],
                      ResolutionPreset.medium,
                      enableAudio: false,
                    );
                    await _cameraController!.initialize();
                    if (mounted) setState(() {});
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.neonCyan.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.flip_camera_ios,
                        color: AppTheme.neonCyan, size: 16),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: _isCameraInitialized && _cameraController != null
                  ? CameraPreview(_cameraController!)
                  : Container(
                      color: AppTheme.bgSecondary,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: AppTheme.neonCyan,
                              strokeWidth: 2,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Initializing camera...',
                              style: GoogleFonts.inter(
                                color: AppTheme.textTertiary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrainingSection() {
    final totalSamples =
        _classes.fold<int>(0, (acc, c) => acc + c.sampleCount);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.psychology, color: AppTheme.neonPurple, size: 18),
              const SizedBox(width: 8),
              Text(
                'Model Training',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.neonCyan.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$totalSamples samples',
                  style: GoogleFonts.jetBrainsMono(
                    color: AppTheme.neonCyan,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Train button
          GestureDetector(
            onTap: _isModelLoaded ? _togglePrediction : null,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: _isModelLoaded
                    ? const LinearGradient(
                        colors: [AppTheme.neonPurple, AppTheme.neonMagenta],
                      )
                    : null,
                color: _isModelLoaded ? null : AppTheme.glassBg,
                borderRadius: BorderRadius.circular(12),
                boxShadow: _isModelLoaded
                    ? [
                        BoxShadow(
                          color: AppTheme.neonPurple.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [],
              ),
              child: Center(
                child: Text(
                  _isPredicting ? 'Stop Preview' : 'Train & Preview Live',
                  style: GoogleFonts.inter(
                    color: _isModelLoaded
                        ? Colors.white
                        : AppTheme.textTertiary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),

          // Prediction bars
          if (_isPredicting && _predictions.isNotEmpty) ...[
            const SizedBox(height: 20),
            ..._classes.map((cls) {
              final score = _predictions[cls.id] ?? 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          cls.name,
                          style: GoogleFonts.inter(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          '${(score * 100).toStringAsFixed(0)}%',
                          style: GoogleFonts.jetBrainsMono(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: score,
                        backgroundColor: Colors.white.withOpacity(0.08),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Color.lerp(
                              AppTheme.neonPurple, AppTheme.neonCyan, score)!,
                        ),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildAddClassButton() {
    return GestureDetector(
      onTap: _addClass,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.15),
            style: BorderStyle.solid,
          ),
        ),
        child: Center(
          child: Text(
            '+ Add Another Class',
            style: GoogleFonts.inter(
              color: AppTheme.neonPurple.withOpacity(0.8),
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExportSection() {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.download, color: AppTheme.neonGreen, size: 18),
              const SizedBox(width: 8),
              Text(
                'Export',
                style: GoogleFonts.inter(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _exportModel,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.file_download,
                      color: AppTheme.neonGreen, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Export JSON Model',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:typed_data';

/// Represents a single classification class in the Teachable Machine.
class TeachableClass {
  final String id;
  String name;
  int sampleCount;

  /// File paths of captured/uploaded sample images.
  final List<String> samplePaths;

  /// Extracted MobileNet feature vectors (1280-dim each).
  final List<Float32List> featureVectors;

  TeachableClass({
    required this.id,
    required this.name,
    this.sampleCount = 0,
    List<String>? samplePaths,
    List<Float32List>? featureVectors,
  })  : samplePaths = samplePaths ?? [],
        featureVectors = featureVectors ?? [];

  /// Add a sample with its feature vector.
  void addSample(String imagePath, Float32List features) {
    samplePaths.insert(0, imagePath);
    featureVectors.insert(0, features);
    sampleCount++;
  }

  /// Remove a sample at a given index.
  void removeSample(int index) {
    if (index < 0 || index >= sampleCount) return;
    samplePaths.removeAt(index);
    featureVectors.removeAt(index);
    sampleCount--;
  }

  /// Clear all samples.
  void clearSamples() {
    samplePaths.clear();
    featureVectors.clear();
    sampleCount = 0;
  }
}

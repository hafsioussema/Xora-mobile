import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/glass_card.dart';

class WorkflowPreviewWidget extends StatefulWidget {
  final Map<String, dynamic>? workflowJson;
  final double height;
  final String? title;

  const WorkflowPreviewWidget({
    super.key,
    required this.workflowJson,
    this.height = 320,
    this.title,
  });

  @override
  State<WorkflowPreviewWidget> createState() => _WorkflowPreviewWidgetState();
}

class _WorkflowPreviewWidgetState extends State<WorkflowPreviewWidget> {
  final TransformationController _transformationController =
      TransformationController();

  String? _lastSignature;
  Size? _lastViewport;

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  double _computeFitScale({
    required Size viewport,
    required double boardWidth,
    required double boardHeight,
  }) {
    if (viewport.width <= 0 || viewport.height <= 0) {
      return 1.0;
    }

    final scaleX = viewport.width / boardWidth;
    final scaleY = viewport.height / boardHeight;
    final baseScale = math.min(scaleX, scaleY);
    final paddedScale = baseScale * 0.92;
    return math.max(0.08, math.min(1.0, paddedScale));
  }

  void _ensureInitialFit({
    required String signature,
    required Size viewport,
    required double boardWidth,
    required double boardHeight,
  }) {
    final viewportChanged = _lastViewport == null ||
        (_lastViewport!.width - viewport.width).abs() > 1 ||
        (_lastViewport!.height - viewport.height).abs() > 1;

    if (_lastSignature == signature && !viewportChanged) {
      return;
    }

    final fitScale = _computeFitScale(
      viewport: viewport,
      boardWidth: boardWidth,
      boardHeight: boardHeight,
    );

    final dx = (viewport.width - boardWidth * fitScale) / 2;
    final dy = (viewport.height - boardHeight * fitScale) / 2;

    _transformationController.value = Matrix4.identity()
      ..translate(dx, dy)
      ..scale(fitScale);

    _lastSignature = signature;
    _lastViewport = viewport;
  }

  @override
  Widget build(BuildContext context) {
    final data = _PreviewData.fromWorkflow(widget.workflowJson);

    if (data.nodes.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: widget.height,
          child: Center(
            child: Text(
              'No workflow preview available yet.',
              style: TextStyle(
                color: AppTheme.textTertiary,
                fontSize: 12,
              ),
            ),
          ),
        ),
      );
    }

    final minX = data.nodes.map((node) => node.x).reduce(math.min);
    final maxX = data.nodes.map((node) => node.x).reduce(math.max);
    final minY = data.nodes.map((node) => node.y).reduce(math.min);
    final maxY = data.nodes.map((node) => node.y).reduce(math.max);

    const nodeWidth = 190.0;
    const nodeHeight = 82.0;
    const horizontalPadding = 140.0;
    const verticalPadding = 110.0;

    final boardWidth =
        math.max(540.0, (maxX - minX) + nodeWidth + horizontalPadding * 2);
    final boardHeight =
        math.max(380.0, (maxY - minY) + nodeHeight + verticalPadding * 2);

    final signature =
        '${data.nodes.length}:${data.edges.length}:${minX.round()}:${maxX.round()}:${minY.round()}:${maxY.round()}';

    final positioned = <_RenderedNode>[];
    for (final node in data.nodes) {
      final left = (node.x - minX) + horizontalPadding;
      final top = (node.y - minY) + verticalPadding;
      positioned.add(
        _RenderedNode(
          data: node,
          rect: Rect.fromLTWH(left, top, nodeWidth, nodeHeight),
        ),
      );
    }

    final rectById = {
      for (final node in positioned) node.data.id: node.rect,
    };

    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.title != null) ...[
            Text(
              widget.title!,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.glassBorder),
              color: AppTheme.bgSecondary.withOpacity(0.6),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final viewport = Size(
                    constraints.maxWidth.isFinite
                        ? constraints.maxWidth
                        : boardWidth,
                    constraints.maxHeight.isFinite
                        ? constraints.maxHeight
                        : widget.height,
                  );

                  _ensureInitialFit(
                    signature: signature,
                    viewport: viewport,
                    boardWidth: boardWidth,
                    boardHeight: boardHeight,
                  );

                  final fitScale = _computeFitScale(
                    viewport: viewport,
                    boardWidth: boardWidth,
                    boardHeight: boardHeight,
                  );

                  return InteractiveViewer(
                    transformationController: _transformationController,
                    minScale: math.max(0.08, fitScale * 0.45),
                    maxScale: math.max(2.8, fitScale * 8),
                    constrained: false,
                    boundaryMargin: const EdgeInsets.all(120),
                    child: SizedBox(
                      width: boardWidth,
                      height: boardHeight,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _EdgePainter(
                                edges: data.edges,
                                rectById: rectById,
                              ),
                            ),
                          ),
                          ...positioned.map((rendered) {
                            final node = rendered.data;
                            final rect = rendered.rect;
                            final nodeColor = _colorForNodeType(node.type);

                            return Positioned(
                              left: rect.left,
                              top: rect.top,
                              width: rect.width,
                              height: rect.height,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: AppTheme.cardSurface.withOpacity(0.92),
                                  border: Border.all(
                                      color: nodeColor.withOpacity(0.55)),
                                  boxShadow: [
                                    BoxShadow(
                                      blurRadius: 16,
                                      color: nodeColor.withOpacity(0.16),
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      node.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        color: nodeColor.withOpacity(0.16),
                                        border: Border.all(
                                            color: nodeColor.withOpacity(0.34)),
                                      ),
                                      child: Text(
                                        _compactType(node.type),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: nodeColor,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _compactType(String type) {
    if (type.trim().isEmpty) return 'unknown';
    final parts = type.split('.');
    return parts.isNotEmpty ? parts.last : type;
  }

  static Color _colorForNodeType(String type) {
    final lower = type.toLowerCase();

    if (lower.contains('webhook') || lower.contains('trigger')) {
      return AppTheme.neonCyan;
    }
    if (lower.contains('discord')) {
      return const Color(0xFF8B9BFF);
    }
    if (lower.contains('telegram')) {
      return const Color(0xFF35B8FF);
    }
    if (lower.contains('twilio') || lower.contains('whatsapp')) {
      return AppTheme.neonGreen;
    }
    if (lower.contains('http') || lower.contains('request')) {
      return AppTheme.neonOrange;
    }
    if (lower.contains('set') ||
        lower.contains('function') ||
        lower.contains('code')) {
      return AppTheme.neonPurple;
    }
    return AppTheme.textSecondary;
  }
}

class _PreviewData {
  final List<_PreviewNode> nodes;
  final List<_PreviewEdge> edges;

  _PreviewData({required this.nodes, required this.edges});

  factory _PreviewData.fromWorkflow(Map<String, dynamic>? workflowJson) {
    if (workflowJson == null) {
      return _PreviewData(nodes: const [], edges: const []);
    }

    final rawNodes = workflowJson['nodes'];
    if (rawNodes is! List) {
      return _PreviewData(nodes: const [], edges: const []);
    }

    final nodes = <_PreviewNode>[];
    for (var i = 0; i < rawNodes.length; i++) {
      final raw = rawNodes[i];
      if (raw is! Map) continue;

      final map = Map<String, dynamic>.from(raw);
      final id = (map['id'] ?? map['name'] ?? 'node-$i').toString();
      final name = (map['name'] ?? 'Node ${i + 1}').toString();
      final type = (map['type'] ?? 'unknown').toString();

      double x = i * 240.0;
      double y = (i % 2 == 0) ? 0.0 : 140.0;
      final position = map['position'];
      if (position is List && position.length >= 2) {
        final px = position[0];
        final py = position[1];
        if (px is num) x = px.toDouble();
        if (py is num) y = py.toDouble();
      }

      nodes.add(_PreviewNode(id: id, name: name, type: type, x: x, y: y));
    }

    if (nodes.isEmpty) {
      return _PreviewData(nodes: const [], edges: const []);
    }

    final byId = <String, _PreviewNode>{
      for (final node in nodes) node.id: node
    };
    final byName = <String, _PreviewNode>{
      for (final node in nodes) node.name: node
    };

    final edges = <_PreviewEdge>[];
    final seen = <String>{};

    void addEdge(String sourceRef, String targetRef) {
      final source = byId[sourceRef] ?? byName[sourceRef];
      final target = byId[targetRef] ?? byName[targetRef];
      if (source == null || target == null) return;
      final key = '${source.id}->${target.id}';
      if (seen.contains(key)) return;
      seen.add(key);
      edges.add(_PreviewEdge(sourceId: source.id, targetId: target.id));
    }

    final rawConnections = workflowJson['connections'];
    if (rawConnections is Map) {
      for (final entry in rawConnections.entries) {
        final sourceRef = entry.key.toString();
        final destinationRefs = <String>[];
        _collectDestinationRefs(entry.value, destinationRefs);
        for (final targetRef in destinationRefs) {
          addEdge(sourceRef, targetRef);
        }
      }
    }

    return _PreviewData(nodes: nodes, edges: edges);
  }

  static void _collectDestinationRefs(dynamic value, List<String> out) {
    if (value is Map) {
      if (value['node'] != null) {
        out.add(value['node'].toString());
      }
      for (final child in value.values) {
        _collectDestinationRefs(child, out);
      }
      return;
    }

    if (value is List) {
      for (final child in value) {
        _collectDestinationRefs(child, out);
      }
    }
  }
}

class _PreviewNode {
  final String id;
  final String name;
  final String type;
  final double x;
  final double y;

  _PreviewNode({
    required this.id,
    required this.name,
    required this.type,
    required this.x,
    required this.y,
  });
}

class _PreviewEdge {
  final String sourceId;
  final String targetId;

  _PreviewEdge({required this.sourceId, required this.targetId});
}

class _RenderedNode {
  final _PreviewNode data;
  final Rect rect;

  _RenderedNode({required this.data, required this.rect});
}

class _EdgePainter extends CustomPainter {
  final List<_PreviewEdge> edges;
  final Map<String, Rect> rectById;

  _EdgePainter({required this.edges, required this.rectById});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.neonCyan.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    for (final edge in edges) {
      final sourceRect = rectById[edge.sourceId];
      final targetRect = rectById[edge.targetId];
      if (sourceRect == null || targetRect == null) continue;

      final source = Offset(sourceRect.right, sourceRect.center.dy);
      final target = Offset(targetRect.left, targetRect.center.dy);

      final deltaX = (target.dx - source.dx).abs();
      final controlOffset = math.max(40.0, deltaX * 0.4);

      final path = Path()
        ..moveTo(source.dx, source.dy)
        ..cubicTo(
          source.dx + controlOffset,
          source.dy,
          target.dx - controlOffset,
          target.dy,
          target.dx,
          target.dy,
        );

      canvas.drawPath(path, paint);

      final pointPaint = Paint()
        ..color = AppTheme.neonCyan.withOpacity(0.7)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(target, 2.2, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _EdgePainter oldDelegate) {
    return oldDelegate.edges != edges || oldDelegate.rectById != rectById;
  }
}

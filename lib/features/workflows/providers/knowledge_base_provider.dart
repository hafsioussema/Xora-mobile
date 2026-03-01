import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/knowledge_base_model.dart';
import '../repositories/workflow_repository.dart';
import 'workflow_providers.dart';

/// Provider pour la base de connaissances d'un workflow spécifique
final knowledgeBaseProvider = StateNotifierProvider.family<KnowledgeBaseNotifier,
    AsyncValue<KnowledgeBaseModel?>, String>((ref, workflowId) {
  return KnowledgeBaseNotifier(
    ref.watch(workflowRepositoryProvider),
    workflowId,
  );
});

class KnowledgeBaseNotifier
    extends StateNotifier<AsyncValue<KnowledgeBaseModel?>> {
  final WorkflowRepository _repository;
  final String _workflowId;

  KnowledgeBaseNotifier(this._repository, this._workflowId)
      : super(const AsyncValue.loading()) {
    getKnowledgeBase();
  }

  Future<void> getKnowledgeBase() async {
    try {
      state = const AsyncValue.loading();
      final kb = await _repository.getKnowledgeBase(_workflowId);
      state = AsyncValue.data(kb);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> createKnowledgeBase(String name, {String? description}) async {
    try {
      state = const AsyncValue.loading();
      final kb = await _repository.createKnowledgeBase(
        workflowId: _workflowId,
        name: name,
        description: description,
      );
      state = AsyncValue.data(kb);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> uploadFile(File file) async {
    final currentKB = state.value;
    if (currentKB == null) {
      // Si la KB n'existe pas, on la crée d'abord (comportement identique au Web)
      await createKnowledgeBase("KB for Workflow $_workflowId");
    }

    // Re-check after potential creation
    final targetKB = state.value;
    if (targetKB == null) return;

    try {
      // On peut optimiser en ajoutant un état "uploading" local si besoin
      await _repository.uploadFile(targetKB.id, file);
      // Rafraîchir pour avoir le nouveau fichier
      await getKnowledgeBase();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> deleteFile(String fileId) async {
    final currentKB = state.value;
    if (currentKB == null) return;

    try {
      await _repository.deleteFile(currentKB.id, fileId);
      // Mise à jour locale pour UI instantanée
      final updatedFiles =
          currentKB.files.where((f) => f.id != fileId).toList();
      state = AsyncValue.data(KnowledgeBaseModel(
        id: currentKB.id,
        userId: currentKB.userId,
        workflowId: currentKB.workflowId,
        name: currentKB.name,
        description: currentKB.description,
        files: updatedFiles,
      ));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

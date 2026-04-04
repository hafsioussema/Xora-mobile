import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/workflow_model.dart';
import '../repositories/workflow_repository.dart';

/// Provider pour le repository
final workflowRepositoryProvider = Provider<WorkflowRepository>((ref) {
  return WorkflowRepository();
});

/// Provider pour la liste des workflows
final workflowListProvider = StateNotifierProvider<WorkflowListNotifier,
    AsyncValue<List<WorkflowModel>>>((ref) {
  return WorkflowListNotifier(ref.watch(workflowRepositoryProvider));
});

class WorkflowListNotifier
    extends StateNotifier<AsyncValue<List<WorkflowModel>>> {
  final WorkflowRepository _repository;

  WorkflowListNotifier(this._repository) : super(const AsyncValue.loading()) {
    getWorkflows();
  }

  Future<void> getWorkflows() async {
    try {
      state = const AsyncValue.loading();
      final workflows = await _repository.getWorkflows();
      // Sort newest first client-side to ensure robustness
      workflows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      state = AsyncValue.data(workflows);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    try {
      final workflows = await _repository.getWorkflows();
      // Sort newest first client-side to ensure robustness
      workflows.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      state = AsyncValue.data(workflows);
    } catch (e, st) {
      if (state.value == null) {
        state = AsyncValue.error(e, st);
      }
    }
  }

  Future<void> toggleWorkflow(String id, bool activate) async {
    final validation = state.value;
    if (validation == null) return;

    final previousState = state;
    final updatedList = validation.map((w) {
      if (w.id == id) {
        return w.copyWith(isActive: activate);
      }
      return w;
    }).toList();
    state = AsyncValue.data(updatedList);

    try {
      await _repository.toggleWorkflow(id, activate);
    } catch (e) {
      state = previousState;
      rethrow;
    }
  }

  Future<void> deleteWorkflow(String id) async {
    final validation = state.value;
    if (validation == null) return;

    final updatedList = validation.where((w) => w.id != id).toList();
    state = AsyncValue.data(updatedList);

    try {
      await _repository.deleteWorkflow(id);
    } catch (e) {
      // Refresh to recover if delete fails
      refresh();
      rethrow;
    }
  }
}

/// Provider pour les stats agrégées (Stats Overview)
final summaryStatsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  final repository = ref.watch(workflowRepositoryProvider);
  return repository.getSummaryStats();
});

/// Provider pour les stats (Family pour passer l'ID et le range)
final workflowStatsProvider = FutureProvider.family
    .autoDispose<WorkflowStatsModel, ({String id, String range})>((ref, arg) {
  final repository = ref.watch(workflowRepositoryProvider);
  return repository.getWorkflowStats(arg.id, range: arg.range);
});

/// Provider pour l'historique d'exécution (Family pour passer l'ID)
final workflowExecutionsProvider = FutureProvider.family
    .autoDispose<List<ExecutionHistoryModel>, String>((ref, workflowId) {
  final repository = ref.watch(workflowRepositoryProvider);
  return repository.getExecutions(workflowId, limit: 10);
});

/// Provider: version history for one workflow
final workflowVersionsProvider = FutureProvider.family
    .autoDispose<List<WorkflowVersionModel>, String>((ref, workflowId) {
  final repository = ref.watch(workflowRepositoryProvider);
  return repository.getWorkflowVersionHistory(workflowId);
});

/// Provider: all n8n credentials linked to the user
final credentialsProvider = StateNotifierProvider.autoDispose<
    CredentialsNotifier, AsyncValue<List<N8nCredentialModel>>>((ref) {
  final repository = ref.watch(workflowRepositoryProvider);
  return CredentialsNotifier(repository);
});

class CredentialsNotifier
    extends StateNotifier<AsyncValue<List<N8nCredentialModel>>> {
  final WorkflowRepository _repository;

  CredentialsNotifier(this._repository) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    try {
      state = const AsyncValue.loading();
      final credentials = await _repository.getN8nCredentials();
      state = AsyncValue.data(credentials);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> remove(String credentialId) async {
    final current = state.value ?? const <N8nCredentialModel>[];
    state = AsyncValue.data(
      current.where((credential) => credential.id != credentialId).toList(),
    );

    try {
      await _repository.deleteN8nCredential(credentialId);
    } catch (e) {
      await load();
      rethrow;
    }
  }
}

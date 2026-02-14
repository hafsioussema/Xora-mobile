import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/template.model.dart';
import '../../../models/analysis_response_model.dart';
import '../../../repositories/template.repository.dart';
import '../viewmodels/template_selection.viewmodel.dart';
import '../widgets/template_preview_card.dart';
import '../widgets/dynamic_form.dart';
import '../widgets/code_viewer.dart';

class TemplateSelectionScreen extends StatefulWidget {
  final AnalysisResponse analysisResult;

  const TemplateSelectionScreen({
    Key? key,
    required this.analysisResult,
  }) : super(key: key);

  @override
  State<TemplateSelectionScreen> createState() => _TemplateSelectionScreenState();
}

class _TemplateSelectionScreenState extends State<TemplateSelectionScreen> {
  @override
  void initState() {
    super.initState();
    // Trigger template selection after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context
          .read<TemplateSelectionViewModel>()
          .selectTemplateFromAnalysis(widget.analysisResult);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TemplateSelectionViewModel(
        repository: TemplateRepository(),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Smart Contract Generation'),
          elevation: 0,
        ),
        body: Consumer<TemplateSelectionViewModel>(
          builder: (context, viewModel, _) {
            // Show loading
            if (viewModel.isLoading && viewModel.selectedTemplate == null) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Selecting best template...'),
                  ],
                ),
              );
            }

            // Show error
            if (viewModel.error != null && viewModel.selectedTemplate == null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Error: ${viewModel.error}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Go Back'),
                    ),
                  ],
                ),
              );
            }

            // Show template and form if code not generated
            if (viewModel.selectedTemplate != null &&
                viewModel.generatedCode == null) {
              return SingleChildScrollView(
                child: Column(
                  children: [
                    TemplatePreviewCard(
                      template: viewModel.selectedTemplate!,
                    ),
                    DynamicForm(
                      template: viewModel.selectedTemplate!,
                      foundParameters:
                          viewModel.selectionResult?.foundParameters ?? [],
                      onSubmit: (parameters) {
                        viewModel.generateContract(parameters);
                      },
                      isLoading: viewModel.isLoading,
                    ),
                  ],
                ),
              );
            }

            // Show generated code
            if (viewModel.generatedCode != null) {
              return SingleChildScrollView(
                child: Column(
                  children: [
                    TemplatePreviewCard(
                      template: viewModel.selectedTemplate!,
                      generatedCode: viewModel.generatedCode!.filledCode,
                    ),
                    Container(
                      height: 400,
                      margin: const EdgeInsets.all(16),
                      child: CodeViewer(
                        code: viewModel.generatedCode!.filledCode,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.edit),
                              label: const Text('Edit Parameters'),
                              onPressed: () {
                                viewModel.reset();
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.check_circle),
                            label: const Text('Deploy'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                            ),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Deployment feature coming soon'),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            // Default empty state
            return Center(
              child: Text(
                'No template selected',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            );
          },
        ),
      ),
    );
  }
}

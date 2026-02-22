import 'package:flutter/foundation.dart';
import '../../../models/template.model.dart';
import '../../../models/analysis_response_model.dart';
import '../../../repositories/template.repository.dart';

class TemplateSelectionViewModel extends ChangeNotifier {
  final TemplateRepository repository;

  List<SmartContractTemplate>? _templates;
  SmartContractTemplate? _selectedTemplate;
  TemplateSelectionResult? _selectionResult;
  GeneratedContractCode? _generatedCode;
  bool _isLoading = false;
  String? _error;

  TemplateSelectionViewModel({required this.repository});

  // Getters
  List<SmartContractTemplate>? get templates => _templates;
  SmartContractTemplate? get selectedTemplate => _selectedTemplate;
  TemplateSelectionResult? get selectionResult => _selectionResult;
  GeneratedContractCode? get generatedCode => _generatedCode;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Load all templates
  Future<void> loadTemplates() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _templates = await repository.getTemplates();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Select template based on analysis results
  Future<void> selectTemplateFromAnalysis(AnalysisResponse analysis) async {
    _isLoading = true;
    _error = null;
    _generatedCode = null;
    notifyListeners();

    try {
      // Get template selection result from API
      _selectionResult = await repository.selectTemplate(analysis);

      // Fetch the selected template
      _selectedTemplate = await repository.getTemplateById(_selectionResult!.templateId);

      _error = null;
    } catch (e) {
      _error = e.toString();
      _selectedTemplate = null;
      _selectionResult = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Change selected template manually
  Future<void> selectTemplate(String templateId) async {
    _isLoading = true;
    _error = null;
    _generatedCode = null;
    notifyListeners();

    try {
      _selectedTemplate = await repository.getTemplateById(templateId);
      _error = null;
    } catch (e) {
      _error = e.toString();
      _selectedTemplate = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Generate contract code from template and parameters
  Future<void> generateContract(Map<String, dynamic> parameters) async {
    if (_selectedTemplate == null) {
      _error = 'No template selected';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _generatedCode = await repository.fillTemplate(
        _selectedTemplate!.id,
        parameters,
      );
      _error = null;
    } catch (e) {
      _error = e.toString();
      _generatedCode = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Reset state
  void reset() {
    _selectedTemplate = null;
    _selectionResult = null;
    _generatedCode = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }

  /// Check if parameter was found in analysis
  bool isParameterFound(String paramKey) {
    return _selectionResult?.foundParameters.contains(paramKey) ?? false;
  }
}

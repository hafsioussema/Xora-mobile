# Phase 2 Mobile Implementation (Flutter)

## Overview
Phase 2 Mobile implements the same smart contract template selection and generation flow as the web version, but for Flutter/Dart.

## Architecture

### Models (`lib/models/template.model.dart`)
- `SmartContractTemplate`: Main template model
- `TemplateParameter`: Individual parameter definition
- `TemplateSelectionResult`: Result of template matching
- `GeneratedContractCode`: Generated contract code
- `AnalysisResponse`: Phase 1 analysis result

### Repository (`lib/repositories/template.repository.dart`)
API client for communicating with the backend:
- `getTemplates()`: Fetch all available templates
- `getTemplateById(templateId)`: Get specific template
- `selectTemplate(analysis)`: Use RAG to find best template
- `fillTemplate(templateId, parameters)`: Generate contract code

### ViewModel (`lib/features/contract_generation/viewmodels/template_selection.viewmodel.dart`)
State management using `ChangeNotifier`:
- Manages template selection state
- Handles loading and errors
- Tracks generated code
- Notifies UI on state changes

### Widgets

#### 1. TemplatePreviewCard
Displays template metadata:
- Title and description
- Category, version, gas usage, parameter count
- Complexity badge (Beginner/Intermediate/Advanced)
- Tags
- Required imports

```dart
TemplatePreviewCard(
  template: myTemplate,
  generatedCode: optionalCode, // For final view
)
```

#### 2. DynamicForm
Auto-generates form from template parameters:
- Text fields for strings
- Number fields for numbers
- Checkboxes for booleans
- Dropdowns for enums
- Real-time validation
- Highlights found parameters from analysis

```dart
DynamicForm(
  template: myTemplate,
  foundParameters: ['tokenName', 'tokenSymbol'],
  onSubmit: (parameters) => generateCode(parameters),
  isLoading: false,
)
```

#### 3. CodeViewer
Displays generated Solidity code:
- Line numbers
- Monospace font display
- Copy to clipboard button
- Download button (future)
- Status bar with language and stats

```dart
CodeViewer(
  code: generatedCode,
  language: 'solidity',
)
```

### Screen (`lib/features/contract_generation/screens/template_selection_screen.dart`)

Main screen coordinating the entire Phase 2 flow:

```dart
TemplateSelectionScreen(
  analysisResult: AnalysisResponse(...),
)
```

**State flow:**
```
Loading → Template Selection (RAG)
   ↓
TemplatePreview + DynamicForm (user fills parameters)
   ↓
Generate Code (fillTemplate API)
   ↓
CodeViewer + Action Buttons (Edit/Deploy)
```

## Usage

### 1. Add Provider Dependency
```yaml
# pubspec.yaml
dependencies:
  provider: ^6.0.0
  http: ^1.1.0
```

### 2. Import in Your Screen
```dart
import 'package:promptchain_mobile/features/contract_generation/index.dart';
import 'package:promptchain_mobile/models/template.model.dart';

// From Phase 1 analysis result
final analysisResult = AnalysisResponse(
  detectedType: 'ERC20',
  confidenceScore: 85,
  features: ['Burnable'],
  requirements: ['burn function'],
  estimatedComplexity: 'beginner',
);

// Navigate to Phase 2
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => TemplateSelectionScreen(
      analysisResult: analysisResult,
    ),
  ),
);
```

### 3. Access Generated Code
The ViewModel holds the generated code:

```dart
final viewModel = context.read<TemplateSelectionViewModel>();
final generatedCode = viewModel.generatedCode?.filledCode;
```

## Features

✅ **RAG Template Matching** - Intelligent template selection based on analysis
✅ **Dynamic Forms** - Auto-generated from template parameters
✅ **Real-time Validation** - Client-side validation before submission
✅ **Found Parameters Highlighting** - Shows detected parameters from Phase 1
✅ **Code Display** - Monospace display with line numbers
✅ **Error Handling** - Graceful error display and recovery
✅ **Loading States** - Visual feedback during API calls
✅ **Responsive UI** - Works on different screen sizes

## API Integration

The repository connects to the same backend as web:

```
Backend: http://localhost:3001/api
Endpoints:
  - GET /templates
  - GET /templates/:id
  - POST /templates/select (expects AnalysisResponse)
  - POST /templates/fill (expects templateId + parameters)
```

## State Management Flow

```
Phase 1 Analysis (from previous screen)
        ↓
AnalysisResponse passed to TemplateSelectionScreen
        ↓
ViewModel.selectTemplateFromAnalysis(analysis)
        ↓
repository.selectTemplate(analysis) → API call
        ↓
setSelectedTemplate() + notifyListeners()
        ↓
UI shows TemplatePreview + DynamicForm
        ↓
User submits form
        ↓
ViewModel.generateContract(parameters)
        ↓
repository.fillTemplate() → API call
        ↓
setGeneratedCode() + notifyListeners()
        ↓
UI shows CodeViewer + Action buttons
```

## Customization

### Change API Base URL
```dart
// In TemplateRepository
static const String baseUrl = 'https://your-api.com/api';
```

### Add Theme Customization
```dart
// Widgets use Theme.of(context) for colors
// Customize in MaterialApp theme
```

### Extend with New Actions
```dart
// After code generation, add buttons:
ElevatedButton(
  onPressed: () => deployContract(generatedCode),
  child: Text('Deploy'),
)
```

## Testing

```dart
test('Template selection from analysis', () async {
  final viewModel = TemplateSelectionViewModel(
    repository: MockTemplateRepository(),
  );
  
  final analysis = AnalysisResponse(...);
  await viewModel.selectTemplateFromAnalysis(analysis);
  
  expect(viewModel.selectedTemplate, isNotNull);
  expect(viewModel.selectionResult, isNotNull);
});

test('Form validation', () {
  final parameter = TemplateParameter(
    key: 'tokenSymbol',
    pattern: '^[A-Z0-9]{1,5}\$',
    required: true,
  );
  
  expect(validateParameter('MAT', parameter), isNull);
  expect(validateParameter('toolongsymbol', parameter), isNotNull);
});
```

## Common Issues

### Issue: API Connection Error
**Solution**: Ensure backend is running on port 3001 and check baseUrl in TemplateRepository

### Issue: Templates Not Loading
**Solution**: Verify backend has templates loaded (check API directly)

### Issue: Form Validation Not Working
**Solution**: Check TemplateParameter definitions match backend schema

## Next Steps

- [ ] Add deployment integration (Hardhat/Truffle)
- [ ] Add syntax highlighting for code viewer
- [ ] Add web3 wallet integration
- [ ] Add transaction history
- [ ] Add offline template caching
- [ ] Add share/export functionality

---

**Phase 2 Mobile Status**: ✅ COMPLETE

Files created: 7 Dart files
Lines of code: ~1200
Estimated implementation time: 5 hours

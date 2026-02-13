import 'package:flutter/material.dart';
import '../../../models/template.model.dart';

class DynamicForm extends StatefulWidget {
  final SmartContractTemplate template;
  final List<String> foundParameters;
  final Function(Map<String, dynamic> parameters) onSubmit;
  final bool isLoading;

  const DynamicForm({
    Key? key,
    required this.template,
    required this.foundParameters,
    required this.onSubmit,
    this.isLoading = false,
  }) : super(key: key);

  @override
  State<DynamicForm> createState() => _DynamicFormState();
}

class _DynamicFormState extends State<DynamicForm> {
  late final _formKey = GlobalKey<FormState>();
  late final Map<String, dynamic> _formValues = {};
  late final Map<String, String?> _errors = {};

  @override
  void initState() {
    super.initState();
    // Initialize form values with defaults
    for (var param in widget.template.parameters) {
      _formValues[param.key] = param.defaultValue ?? '';
      _errors[param.key] = null;
    }
  }

  String? _validateParameter(String value, TemplateParameter param) {
    if (param.required && value.isEmpty) {
      return '${param.label} is required';
    }

    if (value.isEmpty) {
      return null;
    }

    // Validate pattern if exists
    if (param.pattern != null) {
      final regex = RegExp(param.pattern!);
      if (!regex.hasMatch(value)) {
        return 'Invalid format for ${param.label}';
      }
    }

    // Validate number constraints
    if (param.type == 'number') {
      try {
        final numValue = num.parse(value);
        if (param.min != null && numValue < param.min) {
          return '${param.label} must be at least ${param.min}';
        }
        if (param.max != null && numValue > param.max) {
          return '${param.label} must be at most ${param.max}';
        }
      } catch (e) {
        return '${param.label} must be a valid number';
      }
    }

    return null;
  }

  void _handleSubmit() {
    // Validate all fields
    bool isValid = true;
    for (var param in widget.template.parameters) {
      final error = _validateParameter(_formValues[param.key]?.toString() ?? '', param);
      if (error != null) {
        setState(() {
          _errors[param.key] = error;
        });
        isValid = false;
      } else {
        setState(() {
          _errors[param.key] = null;
        });
      }
    }

    if (isValid) {
      widget.onSubmit(_formValues);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PARAMETERS TO FILL',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 16),
              ...widget.template.parameters.map((param) {
                final isFound = widget.foundParameters.contains(param.key);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Parameter label with type and required badge
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      param.key,
                                      style: const TextStyle(
                                        fontFamily: 'Courier',
                                        fontSize: 12,
                                        color: Colors.cyan,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (param.required)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.red.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: Colors.red),
                                        ),
                                        child: const Text(
                                          'Required',
                                          style: TextStyle(
                                            color: Colors.red,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  param.label,
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  param.description,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Colors.grey[600],
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Type: ${param.type}',
                                  style: TextStyle(
                                    fontStyle: FontStyle.italic,
                                    color: Colors.grey[500],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isFound)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.green),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.check_circle,
                                      color: Colors.green, size: 14),
                                  SizedBox(width: 4),
                                  Text(
                                    'Found',
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Input field based on type
                      if (param.type == 'string' || param.type == 'number')
                        TextField(
                          keyboardType: param.type == 'number'
                              ? TextInputType.number
                              : TextInputType.text,
                          onChanged: (value) {
                            _formValues[param.key] = value;
                            setState(() {
                              _errors[param.key] =
                                  _validateParameter(value, param);
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Enter ${param.label}',
                            errorText: _errors[param.key],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: _errors[param.key] != null
                                    ? Colors.red
                                    : Colors.grey[300]!,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: _errors[param.key] != null
                                    ? Colors.red
                                    : Colors.blue,
                              ),
                            ),
                          ),
                        )
                      else if (param.type == 'boolean')
                        CheckboxListTile(
                          title: Text(param.label),
                          value: _formValues[param.key] ?? false,
                          onChanged: (value) {
                            setState(() {
                              _formValues[param.key] = value ?? false;
                              _errors[param.key] = null;
                            });
                          },
                        )
                      else if (param.type == 'enum' && param.enumValues != null)
                        DropdownButtonFormField<String>(
                          value: _formValues[param.key],
                          items: param.enumValues!
                              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _formValues[param.key] = value;
                              _errors[param.key] = null;
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Select ${param.label}',
                            errorText: _errors[param.key],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),

                      // Error message
                      if (_errors[param.key] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.red),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline,
                                    color: Colors.red, size: 16),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errors[param.key]!,
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
              const SizedBox(height: 24),

              // Generate button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: widget.isLoading ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: widget.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Generate Contract',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

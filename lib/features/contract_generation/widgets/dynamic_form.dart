import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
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
  final _formKey = GlobalKey<FormState>();
  Map<String, dynamic> _formValues = {};
  Map<String, String?> _errors = {};
  Map<String, bool> _touched = {};
  Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    _initializeForm();
  }

  @override
  void didUpdateWidget(DynamicForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Re-initialize when template changes (fixes stale form values)
    if (oldWidget.template.id != widget.template.id) {
      _disposeControllers();
      _initializeForm();
    }
  }

  void _initializeForm() {
    _formValues = {};
    _errors = {};
    _touched = {};
    _controllers = {};
    for (var param in widget.template.parameters) {
      final defaultVal = param.defaultValue ?? '';
      final defaultStr = '$defaultVal';
      _formValues[param.key] = defaultStr;
      _errors[param.key] = null;
      _touched[param.key] = false;
      if (param.type == 'string' || param.type == 'number') {
        _controllers[param.key] = TextEditingController(text: defaultStr);
      }
    }
  }

  void _disposeControllers() {
    for (var c in _controllers.values) {
      c.dispose();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  String? _validateParameter(String value, TemplateParameter param) {
    if (param.required && value.isEmpty) {
      return '${param.label} is required';
    }
    if (value.isEmpty) return null;

    if (param.pattern != null) {
      final regex = RegExp(param.pattern!);
      if (!regex.hasMatch(value)) {
        return 'Invalid format for ${param.label}';
      }
    }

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
    bool isValid = true;
    final newErrors = <String, String?>{};
    for (var param in widget.template.parameters) {
      final error = _validateParameter(_formValues[param.key]?.toString() ?? '', param);
      newErrors[param.key] = error;
      if (error != null) isValid = false;
    }
    setState(() {
      _errors = newErrors;
      // Mark all as touched on submit
      for (var key in _touched.keys) {
        _touched[key] = true;
      }
    });
    if (isValid) widget.onSubmit(_formValues);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0d1117),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(LucideIcons.settings2, size: 16, color: AppTheme.neonCyan),
                const SizedBox(width: 8),
                Text(
                  'FILL PARAMETERS',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.neonCyan.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${widget.template.parameters.length} fields',
                    style: TextStyle(color: AppTheme.neonCyan, fontSize: 10),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            ...widget.template.parameters.map((param) {
              final isFound = widget.foundParameters.contains(param.key);
              final hasError = _touched[param.key] == true && _errors[param.key] != null;

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Label row
                    Row(
                      children: [
                        Text(
                          param.key,
                          style: const TextStyle(
                            fontFamily: 'Courier',
                            fontSize: 12,
                            color: Color(0xFF06b6d4),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (param.required)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.red.withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              'Required',
                              style: TextStyle(color: Colors.red.shade300, fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                          ),
                        const Spacer(),
                        if (isFound)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle, color: Colors.green.shade300, size: 12),
                                const SizedBox(width: 4),
                                Text('Auto-detected', style: TextStyle(color: Colors.green.shade300, fontSize: 9, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      param.label,
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      param.description,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11),
                    ),
                    const SizedBox(height: 8),

                    // Input field
                    if (param.type == 'string' || param.type == 'number')
                      TextField(
                        controller: _controllers[param.key],
                        keyboardType: param.type == 'number' ? TextInputType.number : TextInputType.text,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        onChanged: (value) {
                          _formValues[param.key] = value;
                          if (_touched[param.key] == true) {
                            setState(() => _errors[param.key] = _validateParameter(value, param));
                          }
                        },
                        onTapOutside: (_) {
                          // Validate on blur (matches web)
                          setState(() {
                            _touched[param.key] = true;
                            _errors[param.key] = _validateParameter(
                              _formValues[param.key]?.toString() ?? '', param,
                            );
                          });
                        },
                        decoration: InputDecoration(
                          hintText: param.defaultValue != null && param.defaultValue.toString().isNotEmpty
                              ? param.defaultValue.toString()
                              : 'Enter ${param.label}',
                          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.2)),
                          filled: true,
                          fillColor: const Color(0xFF161b22),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: hasError ? Colors.red.withValues(alpha: 0.5) : Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: hasError ? Colors.red : AppTheme.neonCyan,
                            ),
                          ),
                          suffixIcon: param.type == 'number'
                              ? Icon(LucideIcons.hash, size: 14, color: Colors.white.withValues(alpha: 0.3))
                              : null,
                        ),
                      )
                    else if (param.type == 'boolean')
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF161b22),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                        ),
                        child: SwitchListTile(
                          title: Text(param.label, style: const TextStyle(color: Colors.white, fontSize: 13)),
                          value: _formValues[param.key] ?? false,
                          activeColor: AppTheme.neonCyan,
                          onChanged: (value) {
                            setState(() {
                              _formValues[param.key] = value;
                              _errors[param.key] = null;
                            });
                          },
                        ),
                      )
                    else if (param.type == 'enum' && param.enumValues != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF161b22),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                        ),
                        child: DropdownButtonFormField<String>(
                          value: _formValues[param.key],
                          dropdownColor: const Color(0xFF161b22),
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          items: param.enumValues!
                              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _formValues[param.key] = value;
                              _errors[param.key] = null;
                            });
                          },
                          decoration: const InputDecoration(border: InputBorder.none),
                        ),
                      ),

                    // Error (only shown after touch — no duplicate)
                    if (hasError)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red.shade300, size: 14),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _errors[param.key]!,
                                style: TextStyle(color: Colors.red.shade300, fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 8),

            // Generate button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: widget.isLoading ? null : _handleSubmit,
                icon: widget.isLoading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(LucideIcons.sparkles, size: 16),
                label: Text(
                  widget.isLoading ? 'Generating...' : 'Generate Contract',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonCyan.withValues(alpha: 0.15),
                  foregroundColor: AppTheme.neonCyan,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(color: AppTheme.neonCyan.withValues(alpha: 0.5)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

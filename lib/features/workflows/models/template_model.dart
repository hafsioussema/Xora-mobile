class TemplateModel {
  final String id;
  final String name;
  final String description;
  final String icon;
  final List<TemplateConfigField> configFields;
  final bool supportsKnowledgeBase;

  TemplateModel({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    this.configFields = const [],
    this.supportsKnowledgeBase = false,
  });

  factory TemplateModel.fromJson(Map<String, dynamic> json) {
    return TemplateModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      icon: json['icon'] as String,
      configFields: (json['configFields'] as List?)
          ?.map((e) => TemplateConfigField.fromJson(e))
          .toList() ?? [],
      supportsKnowledgeBase: json['supportsKnowledgeBase'] as bool? ?? false,
    );
  }
}

class TemplateConfigField {
  final String key;
  final String label;
  final String type;
  final String? placeholder;
  final dynamic defaultValue;
  final bool required;
  final List<String>? options;
  final bool requiresOAuth;
  final String? oauthType;

  TemplateConfigField({
    required this.key,
    required this.label,
    required this.type,
    this.placeholder,
    this.defaultValue,
    this.required = false,
    this.options,
    this.requiresOAuth = false,
    this.oauthType,
  });

  factory TemplateConfigField.fromJson(Map<String, dynamic> json) {
    return TemplateConfigField(
      key: json['key'] as String,
      label: json['label'] as String,
      type: json['type'] as String,
      placeholder: json['placeholder'] as String?,
      defaultValue: json['default'],
      required: json['required'] as bool? ?? false,
      options: (json['options'] as List?)?.map((e) => e.toString()).toList(),
      requiresOAuth: json['requiresOAuth'] as bool? ?? false,
      oauthType: json['oauthType'] as String?,
    );
  }
}

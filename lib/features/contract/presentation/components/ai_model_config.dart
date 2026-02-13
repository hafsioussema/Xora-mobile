import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AIModelConfig extends StatefulWidget {
  const AIModelConfig({super.key});

  @override
  State<AIModelConfig> createState() => _AIModelConfigState();
}

class _AIModelConfigState extends State<AIModelConfig> {
  String _selectedModel = 'gpt-4o';

  final List<Map<String, dynamic>> _models = [
    {
      'id': 'gpt-4o',
      'name': 'GPT-4o',
      'provider': 'OpenAI',
      'icon': LucideIcons.bot,
      'speed': 'Fast',
      'cost': '\$\$',
    },
    {
      'id': 'claude-3',
      'name': 'Claude 3 Opus',
      'provider': 'Anthropic',
      'icon': LucideIcons.brainCircuit,
      'speed': 'Slow',
      'cost': '\$\$\$',
    },
    {
      'id': 'deepseek',
      'name': 'DeepSeek Coder',
      'provider': 'DeepSeek',
      'icon': LucideIcons.code,
      'speed': 'Fast',
      'cost': '\$',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AI Configuration',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ..._models.map((model) => _buildModelCard(model)),
        const SizedBox(height: 12),
        _buildApiKeyInput(),
      ],
    );
  }

  Widget _buildModelCard(Map<String, dynamic> model) {
    final isSelected = _selectedModel == model['id'];
    return GestureDetector(
      onTap: () => setState(() => _selectedModel = model['id']),
      child: AnimatedContainer(
        duration: 200.ms,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppTheme.neonCyan.withOpacity(0.05) 
              : Colors.white.withOpacity(0.02),
          border: Border.all(
            color: isSelected 
                ? AppTheme.neonCyan.withOpacity(0.3) 
                : Colors.white.withOpacity(0.05),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected 
                    ? AppTheme.neonCyan.withOpacity(0.1) 
                    : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                model['icon'],
                color: isSelected ? AppTheme.neonCyan : Colors.grey,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    model['name'],
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    model['provider'],
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    model['speed'],
                    style: const TextStyle(fontSize: 10, color: Colors.white60),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  model['cost'],
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApiKeyInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: const TextField(
        decoration: InputDecoration(
          hintText: 'sk-... (Optional API Key)',
          hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
          border: InputBorder.none,
          icon: Icon(LucideIcons.key, size: 16, color: Colors.grey),
        ),
        style: TextStyle(color: Colors.white, fontSize: 13),
        obscureText: true,
      ),
    );
  }
}

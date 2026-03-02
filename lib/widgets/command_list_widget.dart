import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/app_theme.dart';
import 'glass_card.dart';

class CommandListWidget extends ConsumerStatefulWidget {
  final List<dynamic> initialItems;
  final Function(List<dynamic>) onChanged;

  const CommandListWidget({
    Key? key,
    required this.initialItems,
    required this.onChanged,
  }) : super(key: key);

  @override
  ConsumerState<CommandListWidget> createState() => _CommandListWidgetState();
}

class _CommandListWidgetState extends ConsumerState<CommandListWidget> {
  late List<Map<String, dynamic>> _items;

  @override
  void initState() {
    super.initState();
    _items = widget.initialItems
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    if (_items.isEmpty) {
      _addItem(); // Start with one item if empty
    }
  }

  void _addItem() {
    setState(() {
      _items.add({'command': '', 'description': '', 'response': ''});
    });
    widget.onChanged(_items);
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
    });
    widget.onChanged(_items);
  }

  void _updateItem(int index, String key, String value) {
    setState(() {
      _items[index][key] = value;
    });
    widget.onChanged(_items);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final item = _items[index];
            return GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Command #${index + 1}',
                        style: const TextStyle(
                          color: AppTheme.neonCyan,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_items.length > 1)
                        IconButton(
                          icon: const Icon(Icons.close, color: AppTheme.errorColor, size: 20),
                          onPressed: () => _removeItem(index),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildInput(
                          value: item['command'] ?? '',
                          hint: '/command',
                          onChanged: (v) => _updateItem(index, 'command', v),
                        ),
                      ),
                      if (item.containsKey('description')) ...[                      
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildInput(
                            value: item['description'] ?? '',
                            hint: 'Description',
                            onChanged: (v) => _updateItem(index, 'description', v),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildInput(
                    value: item['response'] ?? '',
                    hint: 'Response message...',
                    maxLines: 2,
                    onChanged: (v) => _updateItem(index, 'response', v),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton.icon(
            onPressed: _addItem,
            icon: const Icon(Icons.add, color: AppTheme.neonCyan),
            label: const Text(
              'Add Command',
              style: TextStyle(color: AppTheme.neonCyan, fontWeight: FontWeight.bold),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              backgroundColor: AppTheme.neonCyan.withOpacity(0.1),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInput({
    required String value,
    required String hint,
    required Function(String) onChanged,
    int maxLines = 1,
  }) {
    return TextFormField(
      initialValue: value,
      onChanged: onChanged,
      maxLines: maxLines,
      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppTheme.textTertiary),
        filled: true,
        fillColor: const Color(0xFF0A0A12), // Darker inner bg
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/theme_model.dart';

class ThemeSettingsButton extends StatelessWidget {
  final bool onAppBar;

  const ThemeSettingsButton({super.key, this.onAppBar = false});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ThemeModel>();

    final colorScheme = Theme.of(context).colorScheme;

    return IconButton(
      tooltip: 'Appearance',
      onPressed: () {
        showDialog<void>(
          context: context,
          builder: (_) {
            return const _ThemeSettingsDialog();
          },
        );
      },
      icon: Icon(model.isDark ? Icons.dark_mode : Icons.light_mode),
      color: onAppBar ? colorScheme.onPrimary : colorScheme.primary,
    );
  }
}

class _ThemeSettingsDialog extends StatefulWidget {
  const _ThemeSettingsDialog();

  @override
  State<_ThemeSettingsDialog> createState() {
    return _ThemeSettingsDialogState();
  }
}

class _ThemeSettingsDialogState extends State<_ThemeSettingsDialog> {
  late ThemeMode _themeMode;

  late TextEditingController _lectureController;
  late TextEditingController _seminarController;
  late TextEditingController _laboratoryController;

  String? _error;

  @override
  void initState() {
    super.initState();

    final model = context.read<ThemeModel>();

    _themeMode = model.themeMode;

    _lectureController = TextEditingController(
      text: ThemeModel.colorToHex(model.lectureColor),
    );

    _seminarController = TextEditingController(
      text: ThemeModel.colorToHex(model.seminarColor),
    );

    _laboratoryController = TextEditingController(
      text: ThemeModel.colorToHex(model.laboratoryColor),
    );
  }

  @override
  void dispose() {
    _lectureController.dispose();
    _seminarController.dispose();
    _laboratoryController.dispose();

    super.dispose();
  }

  Future<void> _save() async {
    final lecture = ThemeModel.colorFromHex(_lectureController.text);

    final seminar = ThemeModel.colorFromHex(_seminarController.text);

    final laboratory = ThemeModel.colorFromHex(_laboratoryController.text);

    if (lecture == null || seminar == null || laboratory == null) {
      setState(() {
        _error = 'Colors must use HEX format, for example #176B52.';
      });

      return;
    }

    await context.read<ThemeModel>().saveSettings(
      themeMode: _themeMode,
      lectureColor: lecture,
      seminarColor: seminar,
      laboratoryColor: laboratory,
    );

    if (!mounted) {
      return;
    }

    Navigator.of(context).pop();
  }

  void _resetColors() {
    setState(() {
      _lectureController.text = ThemeModel.colorToHex(
        ThemeModel.defaultLectureColor,
      );

      _seminarController.text = ThemeModel.colorToHex(
        ThemeModel.defaultSeminarColor,
      );

      _laboratoryController.text = ThemeModel.colorToHex(
        ThemeModel.defaultLaboratoryColor,
      );

      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('Appearance'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Theme', style: theme.textTheme.titleMedium),

              const SizedBox(height: 12),

              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined),
                    label: Text('Light'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined),
                    label: Text('Dark'),
                  ),
                ],
                selected: {_themeMode},
                onSelectionChanged: (values) {
                  setState(() {
                    _themeMode = values.first;
                  });
                },
              ),

              const SizedBox(height: 28),

              Text('Schedule colors', style: theme.textTheme.titleMedium),

              const SizedBox(height: 6),

              Text('Enter any HEX color.', style: theme.textTheme.bodySmall),

              const SizedBox(height: 16),

              _HexColorField(label: 'Lecture', controller: _lectureController),

              const SizedBox(height: 12),

              _HexColorField(label: 'Seminar', controller: _seminarController),

              const SizedBox(height: 12),

              _HexColorField(
                label: 'Laboratory',
                controller: _laboratoryController,
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ],

              const SizedBox(height: 18),

              TextButton.icon(
                onPressed: _resetColors,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset schedule colors'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),

        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

class _HexColorField extends StatefulWidget {
  final String label;
  final TextEditingController controller;

  const _HexColorField({required this.label, required this.controller});

  @override
  State<_HexColorField> createState() {
    return _HexColorFieldState();
  }
}

class _HexColorFieldState extends State<_HexColorField> {
  @override
  Widget build(BuildContext context) {
    final color = ThemeModel.colorFromHex(widget.controller.text);

    return TextField(
      controller: widget.controller,
      onChanged: (_) {
        setState(() {});
      },
      decoration: InputDecoration(
        labelText: widget.label,
        prefixText: '#',
        suffixIcon: Padding(
          padding: const EdgeInsets.all(11),
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color:
                  color ??
                  Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

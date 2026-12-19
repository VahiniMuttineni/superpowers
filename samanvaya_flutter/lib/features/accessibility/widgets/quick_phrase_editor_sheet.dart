// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';

/// Local UI-only payload returned by [QuickPhraseEditorSheet].
///
/// Intentionally separate from Member 1's pending `QuickPhraseDraft` /
/// `QuickPhraseService` contract.
@immutable
class QuickPhraseFormValue {
  const QuickPhraseFormValue({
    required this.label,
    required this.phraseText,
    required this.category,
    required this.isFavorite,
  });

  final String label;
  final String phraseText;
  final String category;
  final bool isFavorite;
}

/// Callback-based local editor sheet for adding or editing quick phrases.
///
/// Enforces the documented validation lengths (`label` 1–60, `phraseText`
/// 1–300, `category` slug 1–32) without invoking any backend or TTS service.
class QuickPhraseEditorSheet extends StatefulWidget {
  const QuickPhraseEditorSheet({
    super.key,
    this.initialLabel = '',
    this.initialPhraseText = '',
    this.initialCategory = 'general',
    this.initialIsFavorite = false,
    this.isEditing = false,
    this.onSubmit,
  });

  static const int maxLabelLength = 60;
  static const int maxPhraseTextLength = 300;
  static const int maxCategoryLength = 32;

  final String initialLabel;
  final String initialPhraseText;
  final String initialCategory;
  final bool initialIsFavorite;
  final bool isEditing;
  final ValueChanged<QuickPhraseFormValue>? onSubmit;

  static Future<QuickPhraseFormValue?> show(
    BuildContext context, {
    String initialLabel = '',
    String initialPhraseText = '',
    String initialCategory = 'general',
    bool initialIsFavorite = false,
    bool isEditing = false,
  }) {
    return showModalBottomSheet<QuickPhraseFormValue>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => QuickPhraseEditorSheet(
        initialLabel: initialLabel,
        initialPhraseText: initialPhraseText,
        initialCategory: initialCategory,
        initialIsFavorite: initialIsFavorite,
        isEditing: isEditing,
      ),
    );
  }

  @override
  State<QuickPhraseEditorSheet> createState() => _QuickPhraseEditorSheetState();
}

class _QuickPhraseEditorSheetState extends State<QuickPhraseEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelController;
  late final TextEditingController _phraseController;
  late final TextEditingController _categoryController;
  late bool _isFavorite;

  static final RegExp _slugPattern = RegExp(r'^[a-z0-9][a-z0-9_-]*$');

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.initialLabel);
    _phraseController = TextEditingController(text: widget.initialPhraseText);
    _categoryController = TextEditingController(text: widget.initialCategory);
    _isFavorite = widget.initialIsFavorite;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _phraseController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final result = QuickPhraseFormValue(
      label: _labelController.text.trim(),
      phraseText: _phraseController.text.trim(),
      category: _categoryController.text.trim().toLowerCase(),
      isFavorite: _isFavorite,
    );

    widget.onSubmit?.call(result);
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        a11y.pagePadding,
        a11y.pagePadding,
        a11y.pagePadding,
        a11y.pagePadding + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                widget.isEditing ? 'Edit quick phrase' : 'Add quick phrase',
                style: textTheme.titleLarge,
              ),
              SizedBox(height: a11y.sectionSpacing),
              TextFormField(
                key: const Key('phrase_label_field'),
                controller: _labelController,
                maxLength: QuickPhraseEditorSheet.maxLabelLength,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Button label',
                  hintText: 'e.g., Need help',
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Label cannot be empty.';
                  }
                  if (trimmed.length > QuickPhraseEditorSheet.maxLabelLength) {
                    return 'Label must be ${QuickPhraseEditorSheet.maxLabelLength} characters or fewer.';
                  }
                  return null;
                },
              ),
              SizedBox(height: a11y.itemSpacing),
              TextFormField(
                key: const Key('phrase_text_field'),
                controller: _phraseController,
                maxLength: QuickPhraseEditorSheet.maxPhraseTextLength,
                minLines: 2,
                maxLines: 4,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Phrase text',
                  hintText: 'e.g., Could you please assist me?',
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Phrase text cannot be empty.';
                  }
                  if (trimmed.length >
                      QuickPhraseEditorSheet.maxPhraseTextLength) {
                    return 'Phrase text must be ${QuickPhraseEditorSheet.maxPhraseTextLength} characters or fewer.';
                  }
                  return null;
                },
              ),
              SizedBox(height: a11y.itemSpacing),
              TextFormField(
                key: const Key('phrase_category_field'),
                controller: _categoryController,
                maxLength: QuickPhraseEditorSheet.maxCategoryLength,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  hintText: 'general, needs, greetings, or urgent',
                ),
                validator: (value) {
                  final trimmed = value?.trim().toLowerCase() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Category cannot be empty.';
                  }
                  if (trimmed.length >
                      QuickPhraseEditorSheet.maxCategoryLength) {
                    return 'Category must be ${QuickPhraseEditorSheet.maxCategoryLength} characters or fewer.';
                  }
                  if (!_slugPattern.hasMatch(trimmed)) {
                    return 'Use lowercase letters, numbers, hyphens, or underscores.';
                  }
                  return null;
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pin as favorite'),
                value: _isFavorite,
                onChanged: (next) {
                  setState(() {
                    _isFavorite = next;
                  });
                },
              ),
              SizedBox(height: a11y.sectionSpacing),
              Wrap(
                spacing: a11y.itemSpacing,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: <Widget>[
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    key: const Key('phrase_save_button'),
                    onPressed: _submit,
                    child: Text(
                      widget.isEditing ? 'Save changes' : 'Add phrase',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

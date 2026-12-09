import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../theme/app_tokens.dart';
import 'ui/app_buttons.dart';
import 'ui/app_feedback.dart';

typedef CookbookEditorResult = ({String name, String? description});

Future<CookbookEditorResult?> showCookbookEditor(
  BuildContext context, {
  String? initialName,
  String? initialDescription,
  String? title,
  String? actionLabel,
}) {
  return showDialog<CookbookEditorResult>(
    context: context,
    builder: (context) => _CookbookEditorDialog(
      initialName: initialName,
      initialDescription: initialDescription,
      title: title,
      actionLabel: actionLabel,
    ),
  );
}

class _CookbookEditorDialog extends StatefulWidget {
  final String? initialName;
  final String? initialDescription;
  final String? title;
  final String? actionLabel;

  const _CookbookEditorDialog({
    this.initialName,
    this.initialDescription,
    this.title,
    this.actionLabel,
  });

  @override
  State<_CookbookEditorDialog> createState() => _CookbookEditorDialogState();
}

class _CookbookEditorDialogState extends State<_CookbookEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController = TextEditingController(
    text: widget.initialName,
  );
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.initialDescription);

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    Navigator.pop(context, (
      name: name,
      description: description.isEmpty ? null : description,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title ?? context.tr('New cookbook'),
      icon: Icons.collections_bookmark_outlined,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: context.tr('Name'),
                hintText: context.tr('Weeknight dinners'),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return context.tr('Give your cookbook a name.');
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _descriptionController,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: context.tr('Description (optional)'),
                hintText: context.tr('Quick meals the whole family loves'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: context.tr('Cancel'),
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(height: AppSpacing.xs),
        AppButton(
          label: widget.actionLabel ?? context.tr('Create'),
          icon: Icons.check_rounded,
          expand: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}

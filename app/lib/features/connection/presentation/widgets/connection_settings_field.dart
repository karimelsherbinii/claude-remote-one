import 'package:flutter/material.dart';

import '../../../../core/theme/app_sizes.dart';
import '../../../../core/widgets/default_labeled_field.dart';

/// One left-to-right connection field (address, token, Access keys) with its
/// label above it. Secret fields hide what is typed.
class ConnectionSettingsField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hintText;
  final bool obscureText;
  final TextInputType keyboardType;

  const ConnectionSettingsField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultLabeledField(
      label: label,
      field: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        textDirection: TextDirection.ltr,
        autocorrect: false,
        enableSuggestions: false,
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          hintText: hintText,
          constraints: BoxConstraints(minHeight: AppSizes.fieldHeight),
        ),
      ),
    );
  }
}

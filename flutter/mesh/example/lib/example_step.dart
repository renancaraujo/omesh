import 'package:material_ui/material_ui.dart';

/// One step of the walkthrough that follows an example.
class ExampleStep {
  const ExampleStep({
    required this.title,
    required this.text,
    required this.view,
    required this.code,
  });

  final String title;
  final String text;
  final Widget view;
  final String code;
}

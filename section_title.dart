import 'package:flutter/material.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action});
  final String title;
  final String? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF10213D)))),
      if (action != null) Text(action!, style: const TextStyle(color: Color(0xFF9A793B), fontWeight: FontWeight.w700)),
    ],
  );
}

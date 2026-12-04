import 'package:flutter/material.dart';

/// TEMPORARY: stands in for screens not written yet so the app runs.
/// Replace each use in router.dart as the real screens are added, then delete this file.
class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen(this.title, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(child: Text('$title — coming next')),
  );
}
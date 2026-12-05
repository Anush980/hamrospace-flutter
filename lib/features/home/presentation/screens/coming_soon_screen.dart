import 'package:flutter/material.dart';
import 'package:hamrospace/core/widgets/state_views.dart';

/// Placeholder for tabs whose backend endpoints don't exist yet.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: EmptyView(icon: icon, title: title, message: message),
      );
}

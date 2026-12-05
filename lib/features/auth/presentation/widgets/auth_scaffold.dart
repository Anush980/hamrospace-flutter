import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/widgets/app_logo.dart';

/// Shared layout for login / register / forgot / reset screens.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.showBack = true,
    this.onClose,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final bool showBack;

  /// Shows a close (X) button; guests can dismiss login/register and keep browsing.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: showBack && context.canPop()
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => context.pop(),
              )
            : null,
        actions: [
          if (onClose != null)
            IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close_rounded),
              onPressed: onClose,
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const AppLogo(height: 28),
                    const SizedBox(width: 8),
                    const AppWordmark(size: 20),
                  ]),
                  const SizedBox(height: 28),
                  Text(title, style: t.headlineLarge),
                  if (subtitle != null) ...[
                    const SizedBox(height: 8),
                    Text(subtitle!, style: t.bodyLarge),
                  ],
                  const SizedBox(height: 28),
                  child,
                  if (footer != null) ...[const SizedBox(height: 24), Center(child: footer!)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

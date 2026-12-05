import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrospace/core/router/app_router.dart';
import 'package:hamrospace/core/theme/app_palette.dart';
import 'package:hamrospace/core/widgets/app_button.dart';

/// Shown on tabs that need an account. Login returns the user to [from].
class GuestGate extends StatelessWidget {
  const GuestGate({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    required this.from,
  });

  final String title;
  final String message;
  final IconData icon;
  final String from;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: p.primarySoft, shape: BoxShape.circle),
                child: Icon(icon, size: 32, color: p.primarySoftText),
              ),
              const SizedBox(height: 20),
              Text('Log in to continue', style: t.titleLarge, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(message, style: t.bodyLarge, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              AppButton(label: 'Log in', onPressed: () => context.push(AppRoutes.loginWith(from))),
              const SizedBox(height: 8),
              AppButton(
                label: 'Create account',
                variant: AppButtonVariant.secondary,
                onPressed: () => context.push(AppRoutes.registerWith(from)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

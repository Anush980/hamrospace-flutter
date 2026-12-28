part of 'add_listing_screen.dart';

class _PhotoDraft {
  _PhotoDraft.existing(ListingImage this.existing) : localPath = null;
  _PhotoDraft.local(String this.localPath) : existing = null;

  final ListingImage? existing;
  final String? localPath;

  String? get objectKey => existing?.objectKey ?? existing?.imageUrl;
}

class _TypeChoice {
  const _TypeChoice({
    required this.key,
    required this.label,
    required this.icon,
    required this.types,
    required this.legacy,
  });

  final String key;
  final String label;
  final IconData icon;
  final List<ListingTypeInfo> types;
  final PropertyType legacy;
}

// ------------------------------------------------------------------ widgets

class _TypeTile extends StatelessWidget {
  const _TypeTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: AnimatedContainer(
        duration: duration,
        decoration: BoxDecoration(
          color: selected ? p.surfaceAlt : p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? p.ink : p.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 28, color: selected ? p.ink : p.muted),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall?.copyWith(color: p.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      button: true,
      label: '$title. $subtitle',
      child: AnimatedContainer(
        duration: duration,
        decoration: BoxDecoration(
          color: selected ? p.surfaceAlt : p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? p.ink : p.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: p.surfaceAlt,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                  ),
                  child: Icon(icon, color: selected ? p.ink : p.muted),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: t.titleSmall?.copyWith(color: p.ink)),
                      const SizedBox(height: 2),
                      Text(subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(color: p.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _RadioDot(selected: selected),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? p.ink : p.inputBorder,
          width: selected ? 2 : 1.5,
        ),
      ),
      child: selected
          ? Padding(
              padding: const EdgeInsets.all(4),
              child: DecoratedBox(
                decoration: BoxDecoration(color: p.ink, shape: BoxShape.circle),
              ),
            )
          : null,
    );
  }
}

class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    super.key,
    required this.values,
    required this.labels,
    required this.value,
    required this.onChanged,
  });

  final List<T> values;
  final Map<T, String> labels;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Row(children: [
        for (final v in values)
          Expanded(
            child: Semantics(
              selected: v == value,
              button: true,
              label: labels[v] ?? '$v',
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onChanged(v),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: v == value ? p.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: v == value ? Border.all(color: p.line) : null,
                  ),
                  child: Text(
                    labels[v] ?? '$v',
                    textAlign: TextAlign.center,
                    style: t.labelMedium?.copyWith(
                      color: v == value ? p.ink : p.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _ReadOnlyPurpose extends StatelessWidget {
  const _ReadOnlyPurpose({required this.label, required this.p, required this.t});
  final String label;
  final AppPalette p;
  final TextTheme t;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Row(children: [
        Icon(Icons.lock_outline_rounded, size: 18, color: p.muted),
        const SizedBox(width: 10),
        Text(label, style: t.titleSmall?.copyWith(color: p.ink)),
        const Spacer(),
        Text('Only option', style: t.bodySmall?.copyWith(color: p.muted)),
      ]),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.required = false,
    this.errorText,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final bool required;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.line))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
          Expanded(child: Text(required ? '$label *' : label,
              style: t.titleSmall?.copyWith(color: p.ink))),
          Semantics(
            button: true,
            label: 'Decrease $label',
            child: IconButton.filledTonal(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              onPressed: value <= min ? null : () => onChanged(value - 1),
              icon: const Icon(Icons.remove_rounded),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text('$value',
                textAlign: TextAlign.center, style: t.titleMedium),
          ),
          Semantics(
            button: true,
            label: 'Increase $label',
            child: IconButton.filledTonal(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              onPressed: value >= max ? null : () => onChanged(value + 1),
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ]),
          if (errorText != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(errorText!,
                  style: t.bodySmall?.copyWith(color: p.error)),
            ),
        ]),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          color: selected ? p.surfaceAlt : p.surface,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: selected ? p.ink : p.inputBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Center(
                  child: Text(
                    label,
                    style: t.labelMedium?.copyWith(
                      color: selected ? p.ink : p.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecChoiceRow extends StatelessWidget {
  const _SpecChoiceRow({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.required = false,
    this.errorText,
  });

  final String label;
  final List<String> options;
  final String? value;
  final ValueChanged<String> onChanged;
  final bool required;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(required ? '$label *' : label, style: t.labelMedium),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final option in options)
          _ChoiceChip(
            label: option,
            selected: value == option,
            onTap: () => onChanged(option),
          ),
      ]),
      if (errorText != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(errorText!, style: t.bodySmall?.copyWith(color: t.bodySmall?.color)),
        ),
    ]);
  }
}

class _SpecTextField extends StatelessWidget {
  const _SpecTextField({
    super.key,
    required this.label,
    required this.controller,
    this.unit,
    this.keyboardType,
    this.required = false,
    this.errorText,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? unit;
  final TextInputType? keyboardType;
  final bool required;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: required ? '$label *' : label,
        hintText: unit == null ? null : 'in $unit',
        suffixText: unit,
        errorText: errorText,
      ),
    );
  }
}

class _LocationSummary extends StatelessWidget {
  const _LocationSummary({
    required this.p,
    required this.t,
    required this.address,
    required this.area,
  });

  final AppPalette p;
  final TextTheme t;
  final String address;
  final String area;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: p.inputBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.place_outlined, color: p.muted, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Exact address',
                  style: t.labelMedium?.copyWith(color: p.muted)),
              const SizedBox(height: 4),
              Text(
                address.trim().isEmpty ? 'Pick a location on the map' : address.trim(),
                style: t.bodyMedium?.copyWith(
                  color: address.trim().isEmpty ? p.muted : p.ink,
                ),
              ),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Divider(color: p.line, height: 1),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.visibility_outlined, color: p.muted, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Area shown to guests',
                  style: t.labelMedium?.copyWith(color: p.muted)),
              const SizedBox(height: 4),
              Text(
                area.trim().isEmpty ? 'Set from the map location' : area.trim(),
                style: t.bodyMedium?.copyWith(
                  color: area.trim().isEmpty ? p.muted : p.ink,
                ),
              ),
            ]),
          ),
        ]),
      ]),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote({required this.p, required this.t});
  final AppPalette p;
  final TextTheme t;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.button),
        border: Border.all(color: p.line),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.lock_outline_rounded, size: 16, color: p.muted),
        const SizedBox(width: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 150),
          child: Text(
            'Exact location may stay hidden publicly until accepted',
            maxLines: 2,
            style: t.bodySmall?.copyWith(color: p.muted),
          ),
        ),
      ]),
    );
  }
}

class _DashedBox extends StatelessWidget {
  const _DashedBox({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: 'Add photos',
      child: InkWell(
        onTap: onTap,
        child: CustomPaint(
          painter: _DashedPainter(color: p.inputBorder),
          child: SizedBox(
            width: double.infinity,
            height: 170,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _DashedPainter extends CustomPainter {
  const _DashedPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 7.0;
    const gap = 5.0;
    const radius = 18.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    void dashedLine(Offset from, Offset to) {
      final dx = to.dx - from.dx;
      final dy = to.dy - from.dy;
      final length = math.sqrt(dx * dx + dy * dy);
      if (length <= 0) return;
      final ux = dx / length;
      final uy = dy / length;
      var at = 0.0;
      while (at < length) {
        final end = (at + dash).clamp(at, length).toDouble();
        canvas.drawLine(
          Offset(from.dx + ux * at, from.dy + uy * at),
          Offset(from.dx + ux * end, from.dy + uy * end),
          paint,
        );
        at += dash + gap;
      }
    }

    // Four straight runs, inset at the corners so they read as a rounded box.
    dashedLine(Offset(radius, 1), Offset(size.width - radius, 1));
    dashedLine(
        Offset(size.width - 1, radius), Offset(size.width - 1, size.height - radius));
    dashedLine(
        Offset(size.width - radius, size.height - 1), Offset(radius, size.height - 1));
    dashedLine(Offset(1, size.height - radius), Offset(1, radius));

    final arcPaint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawArc(Rect.fromLTWH(0, 0, radius * 2, radius * 2), 3.14159, 1.5708, false, arcPaint);
    canvas.drawArc(
        Rect.fromLTWH(size.width - radius * 2, 0, radius * 2, radius * 2),
        -1.5708, 1.5708, false, arcPaint);
    canvas.drawArc(
        Rect.fromLTWH(size.width - radius * 2, size.height - radius * 2, radius * 2, radius * 2),
        0, 1.5708, false, arcPaint);
    canvas.drawArc(
        Rect.fromLTWH(0, size.height - radius * 2, radius * 2, radius * 2),
        1.5708, 1.5708, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _DashedPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
    );
  }
}

IconData _amenityIcon(Amenity a) {
  final key = '${a.iconUrl ?? ''} ${a.name}'.toLowerCase();
  if (key.contains('wifi')) return Icons.wifi_rounded;
  if (key.contains('parking')) return Icons.local_parking_rounded;
  if (key.contains('water') || key.contains('hot')) return Icons.local_drink_outlined;
  if (key.contains('kitchen')) return Icons.kitchen_outlined;
  if (key.contains('security')) return Icons.security_outlined;
  if (key.contains('washer') || key.contains('laundry')) return Icons.local_laundry_service_outlined;
  if (key.contains('tv')) return Icons.tv_outlined;
  if (key.contains('lift') || key.contains('elevator')) return Icons.elevator_outlined;
  if (key.contains('balcony')) return Icons.balcony_outlined;
  return Icons.check_circle_outline_rounded;
}

class _AmenityTile extends StatelessWidget {
  const _AmenityTile({
    super.key,
    required this.amenity,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final Amenity amenity;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      button: true,
      label: amenity.name,
      child: AnimatedContainer(
        duration: duration,
        decoration: BoxDecoration(
          color: selected ? p.surfaceAlt : p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? p.ink : p.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(_amenityIcon(amenity),
                          size: 28, color: selected ? p.ink : p.muted),
                      const SizedBox(height: 8),
                      Text(
                        amenity.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelMedium?.copyWith(
                          color: p.ink,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Icon(Icons.check_circle_rounded,
                        size: 18, color: p.ink),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.title,
    required this.lines,
    required this.onEdit,
    this.maxLines,
    this.actionLabel = 'Edit',
    this.actionKey,
  });

  final String title;
  final List<String> lines;
  final VoidCallback onEdit;
  final int? maxLines;
  final String actionLabel;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(title, style: t.titleSmall)),
          TextButton(
            key: actionKey,
            onPressed: onEdit,
            child: Text(actionLabel),
          ),
        ]),
        for (final l in lines.where((e) => e.isNotEmpty))
          Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 2),
            child: Text(
              l,
              style: t.bodyMedium,
              maxLines: maxLines,
              overflow: maxLines == null ? null : TextOverflow.ellipsis,
            ),
          ),
      ]),
    );
  }
}

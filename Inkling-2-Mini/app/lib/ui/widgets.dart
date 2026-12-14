import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';

/// Zeigt einen Tag mit ‹ › Navigation; wählt lokal das Datum.
class DayNavigator extends StatelessWidget {
  final String date;
  final ValueChanged<String> onChanged;

  const DayNavigator({super.key, required this.date, required this.onChanged});

  String _shift(String date, int delta) {
    final d = DateTime.parse(date).add(Duration(days: delta));
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final today = _toDateString(DateTime.now());
    final isToday = date == today;
    final isYesterday = date == _shift(today, -1);
    final label = isToday
        ? context.t('common.today')
        : isYesterday
            ? context.t('common.yesterday')
            : date;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: context.t('common.back'),
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onChanged(_shift(date, -1)),
        ),
        GestureDetector(
          onTap: () => _pickDate(context),
          child: Chip(
            avatar: Icon(isToday ? Icons.today : Icons.calendar_today_outlined, size: 16),
            label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
        ),
        IconButton(
          tooltip: context.t('common.today'),
          icon: const Icon(Icons.chevron_right),
          onPressed: () => onChanged(_shift(date, 1)),
        ),
      ],
    );
  }

  static String _toDateString(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate(BuildContext context) async {
    final initial = DateTime.parse(date);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      onChanged('${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}');
    }
  }
}

/// Zeigt die erste Zeile einer Karte mit Titel/Label.
class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const SectionTitle({super.key, required this.title, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ),
              ],
            ),
          ),
          ...[?trailing],
        ],
      ),
    );
  }
}

/// Kleiner Tabellenzeiger für eine Nährstoffangabe (Name + Wert).
class NutrientRow extends StatelessWidget {
  final String label;
  final String? value;
  final double? progress; // 0..1

  const NutrientRow({super.key, required this.label, this.value, this.progress});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface))),
          if (value != null)
            Text(value!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface))
          else
            Text('—', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// Dezente Fortschrittsanzeige (kreisförmig).
class ProgressCircle extends StatelessWidget {
  final double value; // 0..1
  final String label;
  final Color? color;

  const ProgressCircle({super.key, required this.value, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 96,
          width: 96,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: clamped,
                strokeWidth: 10,
                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                color: color ?? Theme.of(context).colorScheme.primary,
                strokeCap: StrokeCap.round,
              ),
              Text(
                '${(clamped * 100).round()}%',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500), textAlign: TextAlign.center),
      ],
    );
  }
}

/// Fortschrittsbalken (horizontal) mit Text-|-Balken.
class ProgressBarSection extends StatelessWidget {
  final String label;
  final double value;
  final double? max; // null = unbegrenzt
  final String? suffix;

  const ProgressBarSection({super.key, required this.label, required this.value, this.max, this.suffix});

  @override
  Widget build(BuildContext context) {
    final ratio = max == null ? 0.0 : (value / max!).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF6D766C)), overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: max == null ? null : ratio, backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest, valueColor: AlwaysStoppedAnimation(Theme.of(context).colorScheme.primary)),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 100,
            child: Text(suffix ?? value.toStringAsFixed(0), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

/// Dezenter Info-Kasten mit Icon & Text.
class InfoBox extends StatelessWidget {
  final String? icon;
  final String text;
  final Color? background;

  const InfoBox({super.key, this.icon, required this.text, this.background});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background ?? Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(_iconFromString(icon!), size: 20),
            const SizedBox(width: 12),
          ],
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4))),
        ],
      ),
    );
  }

  static IconData _iconFromString(String name) {
    switch (name) {
      case 'info':
        return Icons.info_outline;
      case 'lightbulb':
        return Icons.lightbulb_outline;
      case 'lock':
        return Icons.lock_outline;
      case 'warning':
        return Icons.warning_amber_outlined;
      case 'privacy':
        return Icons.privacy_tip_outlined;
      default:
        return Icons.info_outline;
    }
  }
}

/// Wochentag-Ansicht: Kartenspalte mit mehrstem Inhalt.
class SectionLabel extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;

  const SectionLabel({super.key, required this.text, this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: [
            if (icon != null) ...[Icon(icon, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant), const SizedBox(width: 10)],
            Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

/// Tooltip-Abschnitt für leeren Zustand.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  const EmptyState({super.key, required this.icon, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600), textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant), textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}

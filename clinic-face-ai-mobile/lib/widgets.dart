import 'dart:typed_data';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'glass.dart';
import 'treatments.dart';

/// The photo with tappable numbered zone markers (1..10).
/// Markers sit at the web app's ZONE_POS percentages of the photo box.
class PhotoWithMarkers extends StatelessWidget {
  const PhotoWithMarkers({
    super.key,
    required this.imageBytes,
    required this.aspectRatio,
    required this.zones,
    this.selectedZoneId,
    this.onZoneTap,
    this.customMarkers = const [],
  });
  final Uint8List imageBytes;
  final double aspectRatio;
  final List<Zone> zones;
  final int? selectedZoneId;
  final ValueChanged<int>? onZoneTap;

  /// Extra doctor points (11, 12, ...) — v1: not used, kept for the future.
  final List<(int, double, double)> customMarkers;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(imageBytes, fit: BoxFit.cover),
            for (final zone in zones)
              _marker(zone.id, zonePos[zone.id] ?? (50, 50)),
            for (final (num, x, y) in customMarkers) _marker(num, (x, y), custom: true),
          ],
        ),
      ),
    );
  }

  Widget _marker(int number, (double, double) pos) {
    final selected = number == selectedZoneId;
    return Positioned(
      left: pos.$1 / 100,
      top: pos.$2 / 100,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: GestureDetector(
          onTap: onZoneTap == null ? null : () => onZoneTap!(number),
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? ClinicColors.lavender
                  : Colors.white.withValues(alpha: 0.18),
              border: Border.all(
                color: selected
                    ? Colors.white.withValues(alpha: 0.6)
                    : ClinicColors.lavender.withValues(alpha: 0.7),
                width: selected ? 2 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: ClinicColors.lavender.withValues(alpha: selected ? 0.6 : 0.25),
                  blurRadius: selected ? 14 : 8,
                ),
              ],
            ),
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: Center(
                  child: Text(
                    '$number',
                    style: TextStyle(
                      color: selected ? ClinicColors.onLavender : ClinicColors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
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

/// Glow score ring (0..100) with a lavender glow.
class GlowRing extends StatelessWidget {
  const GlowRing({super.key, required this.score, this.size = 120});
  final int score;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: ClinicColors.lavender.withValues(alpha: 0.35),
            blurRadius: 28,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: score / 100,
              strokeWidth: 9,
              backgroundColor: Colors.white.withValues(alpha: 0.10),
              valueColor: const AlwaysStoppedAnimation<Color>(ClinicColors.lavender),
              strokeCap: StrokeCap.round,
            ),
          ),
          ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                width: size - 26,
                height: size - 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$score',
                      style: const TextStyle(
                        color: ClinicColors.text,
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Glow Score',
                      style: TextStyle(color: ClinicColors.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One skin metric: label + value + frosted bar.
class MetricBar extends StatelessWidget {
  const MetricBar({super.key, required this.metric});
  final Metric metric;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  metric.label,
                  style: const TextStyle(color: ClinicColors.text, fontSize: 13.5),
                ),
              ),
              Text(
                '${metric.value}٪',
                style: const TextStyle(
                  color: ClinicColors.lavender,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Align(
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: metric.value / 100,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [ClinicColors.lavenderDeep, ClinicColors.lavender],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: ClinicColors.lavender.withValues(alpha: 0.45),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (metric.evidence.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                metric.evidence,
                style: const TextStyle(color: ClinicColors.muted, fontSize: 12, height: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

/// Before/after compare: draggable glass divider + 3 mode buttons.
/// Shown ONLY after a real after-photo exists (web rule, 2026-12-05).
class CompareSlider extends StatefulWidget {
  const CompareSlider({
    super.key,
    required this.beforeBytes,
    required this.afterBytes,
    required this.aspectRatio,
  });
  final Uint8List beforeBytes;
  final Uint8List afterBytes;
  final double aspectRatio;

  @override
  State<CompareSlider> createState() => _CompareSliderState();
}

class _CompareSliderState extends State<CompareSlider> {
  /// 0 = before only, 1 = split, 2 = after only.
  int _mode = 1;
  double _fraction = 0.5;

  @override
  Widget build(BuildContext context) {
    final showBefore = _mode != 2;
    final showAfter = _mode != 0;
    final split = _mode == 1;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: AspectRatio(
            aspectRatio: widget.aspectRatio,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                return GestureDetector(
                  onHorizontalDragUpdate: split
                      ? (d) => setState(() {
                            _fraction = ((d.localPosition.dx) / w).clamp(0.05, 0.95);
                          })
                      : null,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (showBefore) Image.memory(widget.beforeBytes, fit: BoxFit.cover),
                      if (showAfter)
                        ClipRect(
                          child: Align(
                            alignment: Alignment.centerRight,
                            widthFactor: split ? _fraction : 1,
                            child: Image.memory(widget.afterBytes, fit: BoxFit.cover),
                          ),
                        ),
                      if (split)
                        Positioned(
                          left: _fraction * w - 1,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            width: 2,
                            decoration: BoxDecoration(
                              color: ClinicColors.lavender,
                              boxShadow: [
                                BoxShadow(
                                  color: ClinicColors.lavender.withValues(alpha: 0.7),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (split)
                        Positioned(
                          left: _fraction * w - 21,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ClinicColors.lavender,
                                border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: ClinicColors.lavender.withValues(alpha: 0.6),
                                    blurRadius: 16,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.compare_arrows,
                                color: ClinicColors.onLavender,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      const Positioned(
                        top: 10,
                        right: 10,
                        child: _CompareTag('قبل'),
                      ),
                      const Positioned(
                        top: 10,
                        left: 10,
                        child: _CompareTag('بعد'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GlassPill(
              label: 'فقط قبل',
              selected: _mode == 0,
              onTap: () => setState(() => _mode = 0),
            ),
            const SizedBox(width: 8),
            GlassPill(
              label: 'نصف‌نصف',
              selected: _mode == 1,
              onTap: () => setState(() => _mode = 1),
            ),
            const SizedBox(width: 8),
            GlassPill(
              label: 'فقط بعد',
              selected: _mode == 2,
              onTap: () => setState(() => _mode = 2),
            ),
          ],
        ),
      ],
    );
  }
}

class _CompareTag extends StatelessWidget {
  const _CompareTag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: ClinicColors.text,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

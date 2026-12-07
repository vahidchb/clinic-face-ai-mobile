import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Design tokens — the SAME palette as the clinic web app, no new colors.
/// Glassy surfaces are built from these: translucent fills, soft blur,
/// 1px light borders and a lavender glow.
class ClinicColors {
  static const Color bg = Color(0xFF0F0E13);
  static const Color cardBase = Color(0xFF1A1821);
  static const Color lavender = Color(0xFFB7A6F2);
  static const Color lavenderDeep = Color(0xFF9D8CE8); // same hue, deeper
  static const Color text = Color(0xFFF5F2EC);
  static const Color muted = Color(0xFF9A94A8);
  static const Color border = Color(0xFF2E2A38);
  static const Color onLavender = Color(0xFF17141F);
}

/// The app background: dark base + two soft lavender glows that the
/// frosted-glass cards blur over. Without something behind the glass,
/// glassmorphism has nothing to frost.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: ClinicColors.bg,
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -70,
            child: _glow(300, ClinicColors.lavender.withValues(alpha: 0.20)),
          ),
          Positioned(
            bottom: -110,
            left: -80,
            child: _glow(340, ClinicColors.lavenderDeep.withValues(alpha: 0.13)),
          ),
          Positioned(
            top: MediaQuery.of(context).size.height * 0.42,
            left: -120,
            child: _glow(260, ClinicColors.lavender.withValues(alpha: 0.07)),
          ),
          child,
        ],
      ),
    );
  }

  Widget _glow(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}

/// A frosted-glass card: blur of whatever is behind it, a translucent
/// white/lavender fill, a hairline light border and a soft lavender glow.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.blur = 18,
    this.borderColor,
    this.glow = true,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final Color? borderColor;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Colors.white.withValues(alpha: 0.10),
                ClinicColors.lavender.withValues(alpha: 0.05),
                Colors.white.withValues(alpha: 0.03),
              ],
            ),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor ?? Colors.white.withValues(alpha: 0.14),
            ),
            boxShadow: glow
                ? [
                    BoxShadow(
                      color: ClinicColors.lavender.withValues(alpha: 0.10),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Primary action button: solid lavender gradient (same blue, deeper at
/// the bottom), dark text, soft glow.
class GlassPrimaryButton extends StatelessWidget {
  const GlassPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: ClinicColors.lavender.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: enabled
                  ? [ClinicColors.lavender, ClinicColors.lavenderDeep]
                  : [ClinicColors.muted, ClinicColors.muted],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: enabled ? onPressed : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (busy)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: ClinicColors.onLavender,
                      ),
                    )
                  else if (icon != null)
                    Icon(icon, size: 20, color: ClinicColors.onLavender),
                  if (busy || icon != null) const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      color: ClinicColors.onLavender,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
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

/// Frosted outline button (secondary actions: camera, gallery, sample).
class GlassOutlineButton extends StatelessWidget {
  const GlassOutlineButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Material(
          color: Colors.white.withValues(alpha: 0.06),
          child: InkWell(
            onTap: onPressed,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: ClinicColors.lavender, size: 24),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: ClinicColors.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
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

/// A small frosted pill (chips, intensity selectors, badges).
class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.selectedColor,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color? selectedColor;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (selectedColor ?? ClinicColors.lavender)
        : Colors.white.withValues(alpha: 0.06);
    final fg = selected ? ClinicColors.onLavender : ClinicColors.text;
    final pill = Container(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected
              ? Colors.white.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.14),
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: ClinicColors.lavender.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 13,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
    if (onTap == null) return pill;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: pill,
      ),
    );
  }
}

/// Section title used above every card.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: ClinicColors.lavender,
            borderRadius: BorderRadius.circular(2),
            boxShadow: [
              BoxShadow(
                color: ClinicColors.lavender.withValues(alpha: 0.6),
                blurRadius: 8,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            color: ClinicColors.text,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Frosted error banner (functional red tint — not a brand color).
class GlassErrorBanner extends StatelessWidget {
  const GlassErrorBanner({super.key, required this.message, this.onDismiss});
  final String message;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFFF8A80).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFF8A80).withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline, color: Color(0xFFFF9D94), size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: ClinicColors.text, fontSize: 13.5, height: 1.6),
                ),
              ),
              if (onDismiss != null)
                GestureDetector(
                  onTap: onDismiss,
                  child: const Icon(Icons.close, size: 18, color: ClinicColors.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

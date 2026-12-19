import 'package:flutter/material.dart';
import 'package:wave/theme/wave_theme.dart';

/// Primary gradient call-to-action button used across Wave.
///
/// All sizing and padding live inside the painted [Ink] pill so the gradient
/// and its tactile shadow fill the full button bounds instead of collapsing
/// into a thin bar beneath [ElevatedButton]'s own padding.
class WavePrimaryButton extends StatelessWidget {
  const WavePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.gradientColors,
    required this.borderRadius,
    required this.padding,
    required this.fontSize,
    required this.shadow,
    this.minHeight = 48,
  });

  final String label;
  final VoidCallback? onPressed;
  final List<Color> gradientColors;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final BoxShadow shadow;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [shadow],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        clipBehavior: Clip.antiAlias,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: EdgeInsets.zero,
          minimumSize: Size(0, minHeight),
          shape: RoundedRectangleBorder(borderRadius: borderRadius),
        ).copyWith(elevation: ButtonStyleButton.allOrNull(0)),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: gradientColors),
            borderRadius: borderRadius,
          ),
          child: Container(
            constraints: BoxConstraints(minHeight: minHeight),
            padding: padding,
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: waveText(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

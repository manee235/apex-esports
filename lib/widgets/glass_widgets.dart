import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final double blur;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final List<Color>? borderGradient;
  final Color? customBgColor;
  final bool showGlow;
  final double? width;
  final double? height;

  const GlassCard({
    super.key,
    required this.child,
    this.blur = 12.0,
    this.borderRadius = 16.0,
    this.padding = const EdgeInsets.all(16.0),
    this.margin,
    this.borderGradient,
    this.customBgColor,
    this.showGlow = false,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final Color bgColor = customBgColor ?? (isDark 
        ? AppTheme.darkSurface.withValues(alpha: 0.55) 
        : AppTheme.lightSurface.withValues(alpha: 0.75));

    final List<Color> bGrad = borderGradient ?? (isDark
        ? [AppTheme.darkAccentCyan.withValues(alpha: 0.3), AppTheme.darkAccentPink.withValues(alpha: 0.15)]
        : [AppTheme.lightAccentBlue.withValues(alpha: 0.2), AppTheme.lightAccentPurple.withValues(alpha: 0.1)]);

    final BoxShadow glowShadow = isDark 
        ? BoxShadow(
            color: AppTheme.darkAccentCyan.withValues(alpha: 0.08),
            blurRadius: 16,
            spreadRadius: 2,
          )
        : BoxShadow(
            color: const Color(0x08000000),
            blurRadius: 12,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          );

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: showGlow ? [glowShadow] : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: Colors.transparent, width: 0),
            ),
            child: CustomPaint(
              painter: _GradientBorderPainter(
                borderRadius: borderRadius,
                gradient: LinearGradient(
                  colors: bGrad,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                strokeWidth: 1.2,
              ),
              child: Padding(
                padding: const EdgeInsets.all(0.8), 
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GradientBorderPainter extends CustomPainter {
  final double borderRadius;
  final double strokeWidth;
  final Gradient gradient;

  _GradientBorderPainter({
    required this.borderRadius,
    required this.strokeWidth,
    required this.gradient,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint paint = Paint()
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..shader = gradient.createShader(rect);

    final RRect rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(borderRadius),
    );

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class NeonButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isSecondary;
  final bool isLoading;
  final IconData? icon;
  final Color? customAccentColor;
  final double height;
  final double? width;
  final bool useGradient;

  const NeonButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isSecondary = false,
    this.isLoading = false,
    this.icon,
    this.customAccentColor,
    this.height = 50.0,
    this.width,
    this.useGradient = false, // Changed default to false for "minimal" solid colors
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = customAccentColor ?? (isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue);
    final secondaryAccent = isDark ? AppTheme.darkAccentPink : AppTheme.lightAccentPurple;

    if (isSecondary) {
      return SizedBox(
        width: width,
        height: height,
        child: OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: primaryAccent, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 20),
          ),
          child: isLoading
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: primaryAccent),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: primaryAccent),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      text.toUpperCase(),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: primaryAccent,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                    ),
                  ],
                ),
        ),
      );
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: primaryAccent.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                )
              ]
            : [
                BoxShadow(
                  color: primaryAccent.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                )
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: useGradient ? null : primaryAccent,
            gradient: useGradient 
              ? LinearGradient(
                  colors: [primaryAccent, secondaryAccent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          ),
          child: ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 18, color: Colors.white),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        text.toUpperCase(),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                              fontSize: 14,
                            ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class GlassInput extends StatefulWidget {
  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final VoidCallback? onSuffixTap;
  final bool isPassword;
  final TextInputType keyboardType;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final int maxLines;

  const GlassInput({
    super.key,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.onSuffixTap,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.controller,
    this.validator,
    this.maxLines = 1,
  });

  @override
  State<GlassInput> createState() => _GlassInputState();
}

class _GlassInputState extends State<GlassInput> {
  bool _isFocused = false;
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
  }

  @override
  void didUpdateWidget(covariant GlassInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPassword != widget.isPassword) {
      _obscureText = widget.isPassword;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;

    return Focus(
      onFocusChange: (hasFocus) {
        setState(() {
          _isFocused = hasFocus;
        });
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4.0, bottom: 6.0),
            child: Text(
              widget.label.toUpperCase(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: _isFocused 
                        ? primaryAccent 
                        : (isDark ? AppTheme.darkTextSecondary.withValues(alpha: 0.7) : AppTheme.lightTextSecondary.withValues(alpha: 0.7)),
                  ),
            ),
          ),
          GlassCard(
            blur: 8,
            borderRadius: 12,
            padding: EdgeInsets.zero,
            borderGradient: _isFocused
                ? [primaryAccent, isDark ? AppTheme.darkAccentPink : AppTheme.lightAccentPurple]
                : [
                    isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                    isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.02)
                  ],
            child: TextFormField(
              controller: widget.controller,
              validator: widget.validator,
              keyboardType: widget.keyboardType,
              obscureText: _obscureText,
              maxLines: widget.maxLines,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 15),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: TextStyle(
                  color: isDark 
                      ? AppTheme.darkTextSecondary.withValues(alpha: 0.3) 
                      : AppTheme.lightTextSecondary.withValues(alpha: 0.3),
                  fontSize: 14,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: InputBorder.none,
                prefixIcon: widget.prefixIcon != null 
                    ? Icon(widget.prefixIcon, size: 20, color: _isFocused ? primaryAccent : Colors.grey.withValues(alpha: 0.5))
                    : null,
                suffixIcon: widget.isPassword
                    ? IconButton(
                        icon: Icon(
                          _obscureText ? Icons.visibility_off : Icons.visibility,
                          size: 20,
                          color: _isFocused ? primaryAccent : Colors.grey,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureText = !_obscureText;
                          });
                        },
                      )
                    : widget.suffixIcon != null
                        ? GestureDetector(
                            onTap: widget.onSuffixTap,
                            child: Icon(widget.suffixIcon, size: 20, color: _isFocused ? primaryAccent : Colors.grey),
                          )
                        : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GameStatBadge extends StatelessWidget {
  final String text;
  final String type;
  final Color? customColor;

  const GameStatBadge({
    super.key,
    required this.text,
    required this.type,
    this.customColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color baseColor;

    switch (type.toLowerCase()) {
      case 'win':
      case 'present':
      case 'active':
        baseColor = isDark ? AppTheme.darkAccentGreen : AppTheme.lightAccentGreen;
        break;
      case 'loss':
      case 'absent':
      case 'removed':
        baseColor = isDark ? AppTheme.darkAccentPink : const Color(0xFFFF2E63);
        break;
      case 'draw':
      case 'late':
      case 'benched':
        baseColor = const Color(0xFFFFB800);
        break;
      case 'pending':
      case 'scheduled':
      case 'ongoing':
      case 'excused':
        baseColor = isDark ? AppTheme.darkAccentCyan : AppTheme.lightAccentBlue;
        break;
      default:
        baseColor = customColor ?? (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: isDark ? 0.15 : 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: baseColor.withValues(alpha: isDark ? 0.4 : 0.3),
          width: 0.8,
        ),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: isDark ? baseColor : baseColor.withValues(alpha: 0.9),
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

class ShimmerLoading extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerLoading({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      const Color(0xFF181D35),
                      const Color(0xFF2C325A),
                      const Color(0xFF181D35),
                    ]
                  : [
                      const Color(0xFFE5E7EB),
                      const Color(0xFFF3F4F6),
                      const Color(0xFFE5E7EB),
                    ],
              stops: const [0.0, 0.5, 1.0],
              begin: Alignment(-2.0 + (_controller.value * 4.0), -0.5),
              end: Alignment(0.0 + (_controller.value * 4.0), 0.5),
            ),
          ),
        );
      },
    );
  }
}

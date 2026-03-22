import 'package:flutter/material.dart';
import '../utils/theme.dart';

/// Glassmorphism Container Widget
class GlassmorphismContainer extends StatelessWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final double borderRadius;
  final double blur;
  final Color? color;
  final Border? border;

  const GlassmorphismContainer({
    Key? key,
    required this.child,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.borderRadius = AppTheme.radiusMedium,
    this.blur = 10.0,
    this.color,
    this.border,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? AppTheme.backgroundCard,
        borderRadius: BorderRadius.circular(borderRadius),
        border: border ?? Border.all(color: AppTheme.backgroundBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Container(padding: padding, child: child),
      ),
    );
  }
}

/// Glassmorphism Input Field Widget
class GlassmorphismInput extends StatefulWidget {
  final String placeholder;
  final IconData icon;
  final TextEditingController? controller;
  final bool isPassword;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final bool enabled;
  final String? errorText;

  const GlassmorphismInput({
    Key? key,
    required this.placeholder,
    required this.icon,
    this.controller,
    this.isPassword = false,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.enabled = true,
    this.errorText,
  }) : super(key: key);

  @override
  State<GlassmorphismInput> createState() => _GlassmorphismInputState();
}

class _GlassmorphismInputState extends State<GlassmorphismInput>
    with SingleTickerProviderStateMixin {
  bool _obscureText = true;
  bool _isFocused = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<Color?> _borderColorAnimation;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _borderColorAnimation =
        ColorTween(
          begin: AppTheme.backgroundBorder,
          end: AppTheme.accentPrimary,
        ).animate(
          CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
        );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onFocusChange(bool hasFocus) {
    setState(() {
      _isFocused = hasFocus;
    });

    if (hasFocus) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            height: AppTheme.inputFieldHeight,
            decoration: BoxDecoration(
              color: AppTheme.backgroundInput,
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              border: Border.all(
                color: _borderColorAnimation.value ?? AppTheme.backgroundBorder,
                width: _isFocused ? 2 : 1,
              ),
              boxShadow: _isFocused ? [AppTheme.inputFocusShadow] : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  child: Icon(
                    widget.icon,
                    color: _isFocused
                        ? AppTheme.accentPrimary
                        : AppTheme.textPlaceholder,
                  ),
                ),
                Expanded(
                  child: Focus(
                    onFocusChange: _onFocusChange,
                    child: TextFormField(
                      controller: widget.controller,
                      obscureText: widget.isPassword ? _obscureText : false,
                      keyboardType: widget.keyboardType,
                      validator: widget.validator,
                      onChanged: widget.onChanged,
                      enabled: widget.enabled,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Color(
                          0xFF000000,
                        ), // Pure black for maximum visibility
                      ),
                      decoration: InputDecoration(
                        hintText: widget.placeholder,
                        hintStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF6B7280), // Medium gray for hints
                        ),
                        border: InputBorder.none,
                        errorText: widget.errorText,
                        errorStyle: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.isPassword)
                  Container(
                    width: 56,
                    child: IconButton(
                      icon: Icon(
                        _obscureText ? Icons.visibility : Icons.visibility_off,
                        color: AppTheme.textPlaceholder,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureText = !_obscureText;
                        });
                      },
                    ),
                  ),
                if (!widget.isPassword) const SizedBox(width: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Glassmorphism Button Widget
class GlassmorphismButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool enabled;
  final double? width;
  final double height;
  final IconData? icon;

  const GlassmorphismButton({
    Key? key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.enabled = true,
    this.width,
    this.height = AppTheme.buttonHeight,
    this.icon,
  }) : super(key: key);

  @override
  State<GlassmorphismButton> createState() => _GlassmorphismButtonState();
}

class _GlassmorphismButtonState extends State<GlassmorphismButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    setState(() {
      _isPressed = true;
    });
    _animationController.forward();
  }

  void _onTapUp(TapUpDetails details) {
    setState(() {
      _isPressed = false;
    });
    _animationController.reverse();
  }

  void _onTapCancel() {
    setState(() {
      _isPressed = false;
    });
    _animationController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled =
        widget.enabled && !widget.isLoading && widget.onPressed != null;

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _isPressed ? _scaleAnimation.value : 1.0,
          child: GestureDetector(
            onTapDown: isEnabled ? _onTapDown : null,
            onTapUp: isEnabled ? _onTapUp : null,
            onTapCancel: isEnabled ? _onTapCancel : null,
            onTap: isEnabled ? widget.onPressed : null,
            child: Container(
              width: widget.width,
              height: widget.height,
              decoration: BoxDecoration(
                gradient: isEnabled
                    ? AppTheme.primaryButtonGradient
                    : const LinearGradient(colors: [Colors.grey, Colors.grey]),
                borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                boxShadow: isEnabled
                    ? [
                        _isPressed
                            ? AppTheme.primaryButtonShadow
                            : AppTheme.primaryButtonHoverShadow,
                      ]
                    : null,
              ),
              child: Material(
                color: Colors.transparent,
                child: Center(
                  child: widget.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.icon != null) ...[
                              Icon(widget.icon, color: Colors.white, size: 20),
                              const SizedBox(width: 8),
                            ],
                            Text(widget.text, style: AppTheme.buttonText),
                          ],
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Glassmorphism Text Link Widget
class GlassmorphismTextLink extends StatefulWidget {
  final String text;
  final VoidCallback? onTap;
  final TextAlign textAlign;

  const GlassmorphismTextLink({
    Key? key,
    required this.text,
    this.onTap,
    this.textAlign = TextAlign.center,
  }) : super(key: key);

  @override
  State<GlassmorphismTextLink> createState() => _GlassmorphismTextLinkState();
}

class _GlassmorphismTextLinkState extends State<GlassmorphismTextLink> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: AppTheme.bodyText.copyWith(
            color: _isHovered ? AppTheme.accentPrimary : AppTheme.textMuted,
            decoration: _isHovered
                ? TextDecoration.underline
                : TextDecoration.none,
          ),
          child: Text(widget.text, textAlign: widget.textAlign),
        ),
      ),
    );
  }
}

/// Glassmorphism Background Widget
class GlassmorphismBackground extends StatelessWidget {
  final Widget child;

  const GlassmorphismBackground({Key? key, required this.child})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.authBackgroundGradient,
      ),
      child: child,
    );
  }
}

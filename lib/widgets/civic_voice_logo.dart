import 'package:flutter/material.dart';

class CivicVoiceLogo extends StatelessWidget {
  final double size;
  final Color? primaryColor;
  final Color? secondaryColor;
  final bool showText;

  const CivicVoiceLogo({
    super.key,
    this.size = 80,
    this.primaryColor,
    this.secondaryColor,
    this.showText = false,
  });

  @override
  Widget build(BuildContext context) {
    final primary = primaryColor ?? Theme.of(context).primaryColor;
    final secondary = secondaryColor ?? Colors.green;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primary,
            secondary,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // City skyline
          Positioned(
            bottom: size * 0.15,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildBuilding(size * 0.08, size * 0.25, Colors.white.withOpacity(0.9)),
                SizedBox(width: size * 0.02),
                _buildBuilding(size * 0.06, size * 0.35, Colors.white.withOpacity(0.8)),
                SizedBox(width: size * 0.02),
                _buildBuilding(size * 0.09, size * 0.20, Colors.white.withOpacity(0.9)),
                SizedBox(width: size * 0.02),
                _buildBuilding(size * 0.07, size * 0.30, Colors.white.withOpacity(0.8)),
              ],
            ),
          ),
          
          // Voice waves
          Positioned(
            top: size * 0.25,
            child: Container(
              width: size * 0.6,
              height: size * 0.3,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(size * 0.15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.mic,
                  size: size * 0.2,
                  color: primary,
                ),
              ),
            ),
          ),
          
          if (showText)
            Positioned(
              bottom: -size * 0.3,
              child: Column(
                children: [
                  Text(
                    'CIVIC',
                    style: TextStyle(
                      fontSize: size * 0.15,
                      fontWeight: FontWeight.bold,
                      color: primary,
                      letterSpacing: 2,
                    ),
                  ),
                  Text(
                    'VOICE',
                    style: TextStyle(
                      fontSize: size * 0.15,
                      fontWeight: FontWeight.bold,
                      color: secondary,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBuilding(double width, double height, Color color) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(width * 0.1),
          topRight: Radius.circular(width * 0.1),
        ),
      ),
    );
  }
}

class AnimatedCivicVoiceLogo extends StatefulWidget {
  final double size;
  final Color? primaryColor;
  final Color? secondaryColor;
  final bool showText;

  const AnimatedCivicVoiceLogo({
    super.key,
    this.size = 80,
    this.primaryColor,
    this.secondaryColor,
    this.showText = false,
  });

  @override
  State<AnimatedCivicVoiceLogo> createState() => _AnimatedCivicVoiceLogoState();
}

class _AnimatedCivicVoiceLogoState extends State<AnimatedCivicVoiceLogo>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    
    _rotateController = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    );
    
    _pulseAnimation = Tween<double>(
      begin: 0.95,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
    
    _rotateAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _rotateController,
      curve: Curves.linear,
    ));
    
    _pulseController.repeat(reverse: true);
    _rotateController.repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseAnimation, _rotateAnimation]),
      builder: (context, child) {
        return Transform.scale(
          scale: _pulseAnimation.value,
          child: Transform.rotate(
            angle: _rotateAnimation.value * 0.1, // Subtle rotation
            child: CivicVoiceLogo(
              size: widget.size,
              primaryColor: widget.primaryColor,
              secondaryColor: widget.secondaryColor,
              showText: widget.showText,
            ),
          ),
        );
      },
    );
  }
}
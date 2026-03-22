import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import '../widgets/civic_voice_logo.dart';

/// Utility class to generate PNG files from the custom CivicVoiceLogo widget
class LogoGenerator {
  /// Generate a PNG file from the CivicVoiceLogo widget
  static Future<File?> generateLogoPng({
    required double size,
    String? fileName,
    Color? primaryColor,
    Color? secondaryColor,
  }) async {
    try {
      // Create a RepaintBoundary with the logo widget
      final widget = RepaintBoundary(
        child: Container(
          width: size,
          height: size,
          color: Colors.transparent,
          child: CivicVoiceLogo(
            size: size,
            primaryColor: primaryColor ?? const Color(0xFFEC4899),
            secondaryColor: secondaryColor ?? const Color(0xFF6366F1),
            showText: false, // Don't include text for icons
          ),
        ),
      );

      // Create a widget tree and render it
      final renderView = RenderView(
        view: ui.PlatformDispatcher.instance.views.first,
        child: RenderPositionedBox(
          alignment: Alignment.center,
          child: RenderConstrainedBox(
            additionalConstraints: BoxConstraints.tight(Size(size, size)),
            child: RenderRepaintBoundary(),
          ),
        ),
        configuration: ViewConfiguration.fromView(ui.PlatformDispatcher.instance.views.first),
      );

      // Create the widget and get its render object
      final pipelineOwner = PipelineOwner();
      final buildOwner = BuildOwner(focusManager: FocusManager());
      
      // This is a simplified approach - in practice, you'd need a full widget tree
      // For now, let's create a simpler approach using a custom painter
      
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      
      // Draw the logo manually using the same design as in CivicVoiceLogo
      _drawLogo(canvas, size, primaryColor, secondaryColor);
      
      final picture = recorder.endRecording();
      final image = await picture.toImage(size.toInt(), size.toInt());
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      
      if (byteData == null) return null;
      
      // Save to assets/images directory
      final fileName_ = fileName ?? 'app_logo.png';
      final file = File('assets/images/$fileName_');
      await file.writeAsBytes(byteData.buffer.asUint8List());
      
      return file;
    } catch (e) {
      print('Error generating logo PNG: $e');
      return null;
    }
  }
  
  /// Draw the logo design directly on canvas
  static void _drawLogo(Canvas canvas, double size, Color? primaryColor, Color? secondaryColor) {
    final primary = primaryColor ?? const Color(0xFFEC4899);
    final secondary = secondaryColor ?? const Color(0xFF6366F1);
    final center = Offset(size / 2, size / 2);
    
    // Draw gradient background circle
    final backgroundPaint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        size * 0.4,
        [primary.withOpacity(0.2), secondary.withOpacity(0.1)],
        [0.0, 1.0],
      );
    canvas.drawCircle(center, size * 0.45, backgroundPaint);
    
    // Draw city skyline silhouette
    final skylinePaint = Paint()
      ..color = secondary.withOpacity(0.7)
      ..style = PaintingStyle.fill;
    
    final skylinePath = Path();
    final baseY = size * 0.7;
    
    // Building silhouettes
    skylinePath.moveTo(size * 0.2, baseY);
    skylinePath.lineTo(size * 0.2, size * 0.5);
    skylinePath.lineTo(size * 0.3, size * 0.5);
    skylinePath.lineTo(size * 0.3, size * 0.4);
    skylinePath.lineTo(size * 0.4, size * 0.4);
    skylinePath.lineTo(size * 0.4, size * 0.6);
    skylinePath.lineTo(size * 0.6, size * 0.6);
    skylinePath.lineTo(size * 0.6, size * 0.3);
    skylinePath.lineTo(size * 0.7, size * 0.3);
    skylinePath.lineTo(size * 0.7, size * 0.55);
    skylinePath.lineTo(size * 0.8, size * 0.55);
    skylinePath.lineTo(size * 0.8, baseY);
    skylinePath.close();
    
    canvas.drawPath(skylinePath, skylinePaint);
    
    // Draw microphone icon in center
    final micPaint = Paint()
      ..color = primary
      ..style = PaintingStyle.fill;
    
    // Microphone body (rounded rectangle)
    final micRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - size * 0.05),
        width: size * 0.15,
        height: size * 0.25,
      ),
      Radius.circular(size * 0.075),
    );
    canvas.drawRRect(micRect, micPaint);
    
    // Microphone stand
    final standPaint = Paint()
      ..color = primary
      ..strokeWidth = size * 0.02
      ..style = PaintingStyle.stroke;
    
    canvas.drawLine(
      Offset(center.dx, center.dy + size * 0.12),
      Offset(center.dx, center.dy + size * 0.2),
      standPaint,
    );
    
    // Microphone base
    canvas.drawLine(
      Offset(center.dx - size * 0.08, center.dy + size * 0.2),
      Offset(center.dx + size * 0.08, center.dy + size * 0.2),
      standPaint,
    );
  }
  
  /// Generate multiple sizes for app icons
  static Future<void> generateAppIcons() async {
    final sizes = [16, 32, 48, 64, 128, 256, 512, 1024];
    
    for (final size in sizes) {
      await generateLogoPng(
        size: size.toDouble(),
        fileName: 'app_logo_${size}x$size.png',
      );
    }
    
    // Generate the main app logo
    await generateLogoPng(
      size: 512,
      fileName: 'app_logo.png',
    );
    
    // Generate the civic voice icon
    await generateLogoPng(
      size: 256,
      fileName: 'civics_voice_icon.png',
    );
  }
}
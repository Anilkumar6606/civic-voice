import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Glassmorphism Authentication Theme for Civic Voice
class AppTheme {
  // Glassmorphism Color Palette
  static const Color primaryGradientStart = Color(0xFF6366F1); // #6366f1
  static const Color primaryGradientEnd = Color(0xFF8B5CF6); // #8b5cf6
  static const Color accentPrimary = Color(0xFFEC4899); // #ec4899
  static const Color accentLight = Color(0xFFF472B6); // #f472b6

  // Text Colors
  static const Color textPrimary = Color(0xFFFFFFFF); // #ffffff
  static const Color textSecondary = Color(0xFFE5E7EB); // #e5e7eb
  static const Color textMuted = Color(0xFF9CA3AF); // #9ca3af
  static const Color textPlaceholder = Color(0xFF6B7280); // #6b7280
  static const Color textOnGlass = Color(
    0xFF1F2937,
  ); // Dark text for glassmorphism inputs

  // Background Colors
  static const Color backgroundCard = Color(
    0x1AFFFFFF,
  ); // rgba(255, 255, 255, 0.1)
  static const Color backgroundInput = Color(
    0xE6FFFFFF,
  ); // rgba(255, 255, 255, 0.9) - much more opaque for better text contrast
  static const Color backgroundBorder = Color(
    0x33FFFFFF,
  ); // rgba(255, 255, 255, 0.2)

  // Legacy colors for backward compatibility
  static const Color primaryColor = Color(0xFF2196F3);
  static const Color primaryVariant = Color(0xFF1976D2);
  static const Color secondaryColor = Color(0xFF03DAC6);
  static const Color backgroundColor = Color(0xFFF5F5F5); // Light gray for Feed
  static const Color surfaceColor = Colors.white;
  static const Color errorColor = Color(0xFFB00020);
  static const Color successColor = Color(0xFF4CAF50);
  static const Color warningColor = Color(0xFFFF9800);
  static const Color cardBackground = Color(0xFFFAFAFA);
  static const Color borderColor = Color(0xFFE0E0E0);
  static const Color textPrimaryLegacy = Color(0xFF212121);
  static const Color textSecondaryLegacy = Color(0xFF757575);
  static const Color textHint = Color(0xFFBDBDBD);

  // Glassmorphism Gradient Background
  static const Gradient authBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1E1B4B), // #1e1b4b
      Color(0xFF312E81), // #312e81
      Color(0xFF1E3A8A), // #1e3a8a
    ],
    stops: [0.0, 0.5, 1.0],
  );

  // Primary Button Gradient
  static const Gradient primaryButtonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentPrimary, accentLight],
  );

  // Typography Scale
  static TextStyle get headingLarge => GoogleFonts.poppins(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: textPrimary,
  );

  static TextStyle get bodyText => GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: textSecondary,
  );

  static TextStyle get inputText => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: textPrimary,
  );

  static TextStyle get buttonText => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: textPrimary,
    letterSpacing: 1.0,
  );

  // Spacing System
  static const double spacingXS = 4.0;
  static const double spacingSM = 8.0;
  static const double spacingMD = 16.0;
  static const double spacingLG = 24.0;
  static const double spacingXL = 32.0;
  static const double spacing2XL = 48.0;

  // Border Radius
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 16.0;
  static const double radiusLarge = 24.0;
  static const double radiusPill = 50.0;

  // Component Heights
  static const double inputFieldHeight = 56.0;
  static const double buttonHeight = 56.0;

  // Shadow Styles
  static const BoxShadow primaryButtonShadow = BoxShadow(
    color: Color(0x4DEC4899), // rgba(236, 72, 153, 0.3)
    offset: Offset(0, 8),
    blurRadius: 32,
    spreadRadius: 0,
  );

  static const BoxShadow primaryButtonHoverShadow = BoxShadow(
    color: Color(0x66EC4899), // rgba(236, 72, 153, 0.4)
    offset: Offset(0, 12),
    blurRadius: 40,
    spreadRadius: 0,
  );

  static const BoxShadow inputFocusShadow = BoxShadow(
    color: Color(0x4DEC4899), // rgba(236, 72, 153, 0.3)
    offset: Offset(0, 0),
    blurRadius: 20,
    spreadRadius: 0,
  );

  // Legacy Shadow
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withAlpha(25),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> buttonShadow = [
    BoxShadow(
      color: primaryColor.withAlpha(76),
      blurRadius: 8,
      offset: const Offset(0, 4),
    ),
  ];

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primarySwatch: Colors.blue,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,

      // Color Scheme
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        primaryContainer: primaryVariant,
        secondary: secondaryColor,
        surface: surfaceColor,
        error: errorColor,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimaryLegacy,
        onError: Colors.white,
      ),

      // Text Theme
      textTheme: GoogleFonts.poppinsTextTheme().copyWith(
        headlineLarge: GoogleFonts.poppins(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: textPrimaryLegacy,
        ),
        headlineMedium: GoogleFonts.poppins(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: textPrimaryLegacy,
        ),
        headlineSmall: GoogleFonts.poppins(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: textPrimaryLegacy,
        ),
        titleLarge: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textPrimaryLegacy,
        ),
        titleMedium: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: textPrimaryLegacy,
        ),
        titleSmall: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: textPrimaryLegacy,
        ),
        bodyLarge: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.normal,
          color: textPrimaryLegacy,
        ),
        bodyMedium: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.normal,
          color: textPrimaryLegacy,
        ),
        bodySmall: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.normal,
          color: textSecondaryLegacy,
        ),
        labelLarge: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),

      // App Bar Theme
      appBarTheme: AppBarTheme(
        elevation: 0,
        backgroundColor: surfaceColor,
        foregroundColor: textPrimary,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textPrimaryLegacy,
        ),
        iconTheme: const IconThemeData(color: textPrimaryLegacy),
      ),

      // Card Theme
      cardTheme: const CardThemeData(
        elevation: 0,
        color: surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        shadowColor: Color(0x19000000),
      ),

      // Elevated Button Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Outlined Button Theme
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: const BorderSide(color: primaryColor, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Text Button Theme
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          textStyle: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorColor, width: 2),
        ),
        labelStyle: GoogleFonts.poppins(
          fontSize: 14,
          color: textSecondaryLegacy,
        ),
        hintStyle: GoogleFonts.poppins(fontSize: 14, color: textHint),
      ),

      // Bottom Navigation Bar Theme
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surfaceColor,
        selectedItemColor: primaryColor,
        unselectedItemColor: textSecondaryLegacy,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      // Floating Action Button Theme
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 8,
      ),
    );
  }
}

// Custom Widget Styles
class AppStyles {
  static BoxDecoration cardDecoration = BoxDecoration(
    color: AppTheme.surfaceColor,
    borderRadius: BorderRadius.circular(16),
    boxShadow: AppTheme.cardShadow,
  );

  static BoxDecoration buttonDecoration = BoxDecoration(
    color: AppTheme.primaryColor,
    borderRadius: BorderRadius.circular(12),
    boxShadow: AppTheme.buttonShadow,
  );

  static BoxDecoration avatarDecoration = BoxDecoration(
    shape: BoxShape.circle,
    boxShadow: [
      BoxShadow(
        color: Colors.black.withAlpha(25),
        blurRadius: 4,
        offset: const Offset(0, 2),
      ),
    ],
  );

  // Glassmorphism Input Decoration
  static InputDecoration glassmorphismInput({
    required String placeholder,
    required IconData icon,
    bool isPassword = false,
    VoidCallback? onTogglePassword,
    bool passwordVisible = false,
  }) {
    return InputDecoration(
      hintText: placeholder,
      hintStyle: AppTheme.inputText.copyWith(color: AppTheme.textPlaceholder),
      prefixIcon: Icon(icon, color: AppTheme.textPlaceholder),
      suffixIcon: isPassword
          ? IconButton(
              icon: Icon(
                passwordVisible ? Icons.visibility_off : Icons.visibility,
                color: AppTheme.textPlaceholder,
              ),
              onPressed: onTogglePassword,
            )
          : null,
      filled: true,
      fillColor: AppTheme.backgroundInput,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        borderSide: const BorderSide(color: AppTheme.backgroundBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        borderSide: const BorderSide(color: AppTheme.backgroundBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        borderSide: const BorderSide(color: AppTheme.accentPrimary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        borderSide: const BorderSide(color: Colors.red, width: 2),
      ),
      contentPadding: const EdgeInsets.fromLTRB(56, 16, 20, 16),
    );
  }
}

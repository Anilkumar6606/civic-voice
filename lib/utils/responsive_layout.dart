import 'package:flutter/material.dart';

/// Responsive breakpoints for the application
class ResponsiveBreakpoints {
  static const double mobile = 600;
  static const double tablet = 900;
  static const double desktop = 1200;
  static const double largeDesktop = 1800;
}

/// Screen size categories
enum ScreenSize { mobile, tablet, desktop, largeDesktop }

/// Responsive helper class that provides utilities for creating adaptive layouts
class ResponsiveLayout {
  /// Get the current screen size category
  static ScreenSize getScreenSize(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    
    if (width < ResponsiveBreakpoints.mobile) {
      return ScreenSize.mobile;
    } else if (width < ResponsiveBreakpoints.tablet) {
      return ScreenSize.tablet;
    } else if (width < ResponsiveBreakpoints.desktop) {
      return ScreenSize.desktop;
    } else {
      return ScreenSize.largeDesktop;
    }
  }
  
  /// Check if the current screen is mobile
  static bool isMobile(BuildContext context) {
    return getScreenSize(context) == ScreenSize.mobile;
  }
  
  /// Check if the current screen is tablet
  static bool isTablet(BuildContext context) {
    return getScreenSize(context) == ScreenSize.tablet;
  }
  
  /// Check if the current screen is desktop or larger
  static bool isDesktop(BuildContext context) {
    final size = getScreenSize(context);
    return size == ScreenSize.desktop || size == ScreenSize.largeDesktop;
  }
  
  /// Get responsive value based on screen size
  static T responsiveValue<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
    T? largeDesktop,
  }) {
    final screenSize = getScreenSize(context);
    
    switch (screenSize) {
      case ScreenSize.mobile:
        return mobile;
      case ScreenSize.tablet:
        return tablet ?? mobile;
      case ScreenSize.desktop:
        return desktop ?? tablet ?? mobile;
      case ScreenSize.largeDesktop:
        return largeDesktop ?? desktop ?? tablet ?? mobile;
    }
  }
  
  /// Get responsive padding
  static EdgeInsets responsivePadding(BuildContext context) {
    return EdgeInsets.all(
      responsiveValue(
        context,
        mobile: 16.0,
        tablet: 24.0,
        desktop: 32.0,
        largeDesktop: 40.0,
      ),
    );
  }
  
  /// Get responsive margin
  static EdgeInsets responsiveMargin(BuildContext context) {
    return EdgeInsets.all(
      responsiveValue(
        context,
        mobile: 8.0,
        tablet: 12.0,
        desktop: 16.0,
        largeDesktop: 20.0,
      ),
    );
  }
  
  /// Get grid cross axis count based on screen size
  static int getGridCrossAxisCount(BuildContext context, {
    int mobile = 1,
    int tablet = 2,
    int desktop = 3,
    int largeDesktop = 4,
  }) {
    return responsiveValue(
      context,
      mobile: mobile,
      tablet: tablet,
      desktop: desktop,
      largeDesktop: largeDesktop,
    );
  }
  
  /// Get responsive font size
  static double responsiveFontSize(BuildContext context, double baseSize) {
    final multiplier = responsiveValue(
      context,
      mobile: 0.9,
      tablet: 1.0,
      desktop: 1.1,
      largeDesktop: 1.2,
    );
    return baseSize * multiplier;
  }
  
  /// Get responsive container width
  static double responsiveContainerWidth(BuildContext context) {
    return responsiveValue(
      context,
      mobile: double.infinity,
      tablet: 600.0,
      desktop: 800.0,
      largeDesktop: 1000.0,
    );
  }
}

/// Responsive container widget that adapts its size based on screen size
class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final double? maxWidth;
  final bool centerContent;
  
  const ResponsiveContainer({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.maxWidth,
    this.centerContent = true,
  });
  
  @override
  Widget build(BuildContext context) {
    final containerWidth = maxWidth ?? ResponsiveLayout.responsiveContainerWidth(context);
    final responsivePadding = padding ?? ResponsiveLayout.responsivePadding(context);
    final responsiveMargin = margin ?? ResponsiveLayout.responsiveMargin(context);
    
    Widget content = Container(
      width: containerWidth == double.infinity ? null : containerWidth,
      padding: responsivePadding,
      margin: responsiveMargin,
      child: child,
    );
    
    if (centerContent && containerWidth != double.infinity) {
      content = Center(child: content);
    }
    
    return content;
  }
}

/// Responsive grid widget that automatically adjusts columns based on screen size
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final int mobileColumns;
  final int tabletColumns;
  final int desktopColumns;
  final int largeDesktopColumns;
  final double spacing;
  final double runSpacing;
  final EdgeInsets? padding;
  
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.mobileColumns = 1,
    this.tabletColumns = 2,
    this.desktopColumns = 3,
    this.largeDesktopColumns = 4,
    this.spacing = 16.0,
    this.runSpacing = 16.0,
    this.padding,
  });
  
  @override
  Widget build(BuildContext context) {
    final columns = ResponsiveLayout.responsiveValue(
      context,
      mobile: mobileColumns,
      tablet: tabletColumns,
      desktop: desktopColumns,
      largeDesktop: largeDesktopColumns,
    );
    
    final responsivePadding = padding ?? ResponsiveLayout.responsivePadding(context);
    
    return Padding(
      padding: responsivePadding,
      child: Wrap(
        spacing: spacing,
        runSpacing: runSpacing,
        children: children.map((child) {
          return SizedBox(
            width: (MediaQuery.of(context).size.width - 
                   responsivePadding.horizontal - 
                   (spacing * (columns - 1))) / columns,
            child: child,
          );
        }).toList(),
      ),
    );
  }
}

/// Responsive layout builder that provides different layouts for different screen sizes
class ResponsiveBuilder extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;
  final Widget? largeDesktop;
  
  const ResponsiveBuilder({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
    this.largeDesktop,
  });
  
  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout.responsiveValue(
      context,
      mobile: mobile,
      tablet: tablet,
      desktop: desktop,
      largeDesktop: largeDesktop,
    );
  }
}

/// Responsive sidebar layout for admin dashboards
class ResponsiveSidebarLayout extends StatelessWidget {
  final Widget sidebar;
  final Widget body;
  final bool showSidebarOnMobile;
  final double sidebarWidth;
  final Color? sidebarBackgroundColor;
  
  const ResponsiveSidebarLayout({
    super.key,
    required this.sidebar,
    required this.body,
    this.showSidebarOnMobile = false,
    this.sidebarWidth = 280.0,
    this.sidebarBackgroundColor,
  });
  
  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveLayout.isDesktop(context);
    
    if (isDesktop) {
      return Row(
        children: [
          Container(
            width: sidebarWidth,
            color: sidebarBackgroundColor,
            child: sidebar,
          ),
          Expanded(child: body),
        ],
      );
    } else if (showSidebarOnMobile) {
      return Drawer(
        child: sidebar,
      );
    } else {
      return body;
    }
  }
}

/// Adaptive card widget that changes size and layout based on screen size
class AdaptiveCard extends StatelessWidget {
  final Widget child;
  final double? mobileHeight;
  final double? tabletHeight;
  final double? desktopHeight;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final List<BoxShadow>? boxShadow;
  
  const AdaptiveCard({
    super.key,
    required this.child,
    this.mobileHeight,
    this.tabletHeight,
    this.desktopHeight,
    this.padding,
    this.margin,
    this.borderRadius,
    this.backgroundColor,
    this.boxShadow,
  });
  
  @override
  Widget build(BuildContext context) {
    final height = ResponsiveLayout.responsiveValue(
      context,
      mobile: mobileHeight,
      tablet: tabletHeight,
      desktop: desktopHeight,
    );
    
    final responsivePadding = padding ?? ResponsiveLayout.responsivePadding(context);
    final responsiveMargin = margin ?? ResponsiveLayout.responsiveMargin(context);
    
    return Container(
      height: height,
      margin: responsiveMargin,
      padding: responsivePadding,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white.withOpacity(0.1),
        borderRadius: borderRadius ?? BorderRadius.circular(16),
        boxShadow: boxShadow,
      ),
      child: child,
    );
  }
}

/// Responsive text widget that adjusts font size based on screen size
class ResponsiveText extends StatelessWidget {
  final String text;
  final double baseFontSize;
  final FontWeight? fontWeight;
  final Color? color;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  
  const ResponsiveText(
    this.text, {
    super.key,
    required this.baseFontSize,
    this.fontWeight,
    this.color,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });
  
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: ResponsiveLayout.responsiveFontSize(context, baseFontSize),
        fontWeight: fontWeight,
        color: color,
      ),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
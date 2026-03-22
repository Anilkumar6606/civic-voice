import 'package:flutter/material.dart';
import '../utils/theme.dart';
import '../utils/responsive_layout.dart';

/// Adaptive app bar that changes based on screen size
class AdaptiveAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showBackButton;
  final bool showDrawerButton;
  final List<Widget>? actions;
  final Widget? leading;
  final Color? backgroundColor;
  final double? elevation;
  
  const AdaptiveAppBar({
    super.key,
    required this.title,
    this.showBackButton = true,
    this.showDrawerButton = false,
    this.actions,
    this.leading,
    this.backgroundColor,
    this.elevation,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);
    
    return AppBar(
      title: ResponsiveText(
        title,
        baseFontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
      backgroundColor: backgroundColor ?? Colors.transparent,
      elevation: elevation ?? 0,
      leading: leading ?? (showBackButton 
          ? IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back, color: Colors.white),
            )
          : showDrawerButton && isMobile
              ? IconButton(
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  icon: const Icon(Icons.menu, color: Colors.white),
                )
              : null),
      actions: actions,
      iconTheme: const IconThemeData(color: Colors.white),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(56.0); // Standard AppBar height
}

/// Adaptive bottom navigation bar that shows/hides based on screen size
class AdaptiveBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;
  final List<AdaptiveNavItem> items;
  final Color? backgroundColor;
  final Color? selectedItemColor;
  final Color? unselectedItemColor;
  
  const AdaptiveBottomNav({
    super.key,
    required this.currentIndex,
    required this.items,
    this.onTap,
    this.backgroundColor,
    this.selectedItemColor,
    this.unselectedItemColor,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);
    
    if (!isMobile) {
      return const SizedBox.shrink(); // Hide on larger screens
    }
    
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      type: BottomNavigationBarType.fixed,
      backgroundColor: backgroundColor ?? const Color(0xFF1E1B4B).withOpacity(0.9),
      selectedItemColor: selectedItemColor ?? AppTheme.accentPrimary,
      unselectedItemColor: unselectedItemColor ?? Colors.white.withOpacity(0.6),
      items: items.map((item) => BottomNavigationBarItem(
        icon: Icon(item.icon),
        label: item.label,
        tooltip: item.tooltip,
      )).toList(),
    );
  }
}

/// Navigation item for adaptive navigation
class AdaptiveNavItem {
  final IconData icon;
  final String label;
  final String? tooltip;
  final VoidCallback? onTap;
  
  const AdaptiveNavItem({
    required this.icon,
    required this.label,
    this.tooltip,
    this.onTap,
  });
}

/// Responsive drawer/sidebar that adapts to screen size
class AdaptiveDrawer extends StatelessWidget {
  final List<AdaptiveNavItem> items;
  final int selectedIndex;
  final ValueChanged<int>? onItemTap;
  final String? title;
  final Widget? header;
  final Color? backgroundColor;
  
  const AdaptiveDrawer({
    super.key,
    required this.items,
    this.selectedIndex = 0,
    this.onItemTap,
    this.title,
    this.header,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: backgroundColor ?? const Color(0xFF1E1B4B).withOpacity(0.95),
      child: Column(
        children: [
          if (header != null) 
            header!
          else if (title != null) ...[
            const SizedBox(height: 60),
            Padding(
              padding: const EdgeInsets.all(20),
              child: ResponsiveText(
                title!,
                baseFontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final isSelected = index == selectedIndex;
                
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      item.icon,
                      color: isSelected 
                          ? AppTheme.accentPrimary 
                          : Colors.white.withOpacity(0.7),
                    ),
                    title: Text(
                      item.label,
                      style: TextStyle(
                        color: isSelected 
                            ? AppTheme.accentPrimary 
                            : Colors.white.withOpacity(0.7),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    selected: isSelected,
                    selectedTileColor: AppTheme.accentPrimary.withOpacity(0.1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    onTap: () {
                      if (onItemTap != null) {
                        onItemTap!(index);
                      }
                      if (item.onTap != null) {
                        item.onTap!();
                      }
                      // Close drawer on mobile
                      if (ResponsiveLayout.isMobile(context)) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Responsive sidebar layout for desktop screens
class AdaptiveSidebarLayout extends StatelessWidget {
  final Widget sidebar;
  final Widget body;
  final double sidebarWidth;
  final bool showSidebarOnMobile;
  final Color? sidebarBackgroundColor;
  
  const AdaptiveSidebarLayout({
    super.key,
    required this.sidebar,
    required this.body,
    this.sidebarWidth = 280.0,
    this.showSidebarOnMobile = false,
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
            color: sidebarBackgroundColor ?? const Color(0xFF1E1B4B).withOpacity(0.9),
            child: sidebar,
          ),
          Expanded(child: body),
        ],
      );
    } else {
      return body; // Sidebar will be shown as drawer on mobile
    }
  }
}

/// Complete adaptive scaffold that handles responsive layouts
class AdaptiveScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final List<AdaptiveNavItem>? navigationItems;
  final int selectedNavIndex;
  final ValueChanged<int>? onNavigationChanged;
  final List<Widget>? appBarActions;
  final Widget? floatingActionButton;
  final bool showDrawer;
  final Widget? customDrawer;
  final Color? backgroundColor;
  
  const AdaptiveScaffold({
    super.key,
    required this.title,
    required this.body,
    this.navigationItems,
    this.selectedNavIndex = 0,
    this.onNavigationChanged,
    this.appBarActions,
    this.floatingActionButton,
    this.showDrawer = false,
    this.customDrawer,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);
    final isDesktop = ResponsiveLayout.isDesktop(context);
    
    Widget scaffoldBody = body;
    
    // Add sidebar layout for desktop if navigation items are provided
    if (isDesktop && navigationItems != null && navigationItems!.isNotEmpty) {
      scaffoldBody = AdaptiveSidebarLayout(
        sidebar: AdaptiveDrawer(
          items: navigationItems!,
          selectedIndex: selectedNavIndex,
          onItemTap: onNavigationChanged,
          title: title,
        ),
        body: body,
      );
    }
    
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AdaptiveAppBar(
        title: title,
        showBackButton: !isDesktop,
        showDrawerButton: isMobile && (showDrawer || (navigationItems != null && navigationItems!.isNotEmpty)),
        actions: appBarActions,
      ),
      body: scaffoldBody,
      drawer: (isMobile && (showDrawer || (navigationItems != null && navigationItems!.isNotEmpty)))
          ? (customDrawer ?? AdaptiveDrawer(
              items: navigationItems ?? [],
              selectedIndex: selectedNavIndex,
              onItemTap: onNavigationChanged,
              title: title,
            ))
          : null,
      bottomNavigationBar: navigationItems != null && navigationItems!.isNotEmpty
          ? AdaptiveBottomNav(
              currentIndex: selectedNavIndex,
              onTap: onNavigationChanged,
              items: navigationItems!,
            )
          : null,
      floatingActionButton: floatingActionButton,
    );
  }
}
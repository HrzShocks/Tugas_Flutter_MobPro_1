import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../widgets/responsive_container.dart';
import '../dashboard/dashboard_screen.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';
import '../subject/subject_screen.dart';
import '../task_list/task_list_screen.dart';

class MainScreen extends StatefulWidget {
  final String role;
  const MainScreen({super.key, required this.role});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    HapticFeedback.lightImpact();
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        role: widget.role,
        onNavigateTab: _selectTab,
      ),
      TaskListScreen(role: widget.role),
      SubjectScreen(role: widget.role),
      HistoryScreen(role: widget.role),
      ProfileScreen(role: widget.role),
    ];

    final isDark = AppPalette.isDark;
    final lipColor = isDark
        ? const Color(0xFF041412)
        : const Color(0xFF99E6DA);

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: ResponsiveContainer(
            maxWidth: 520,
            alignment: Alignment.bottomCenter,
            child: Container(
              decoration: BoxDecoration(
                color: lipColor,
                borderRadius: BorderRadius.circular(28),
                boxShadow: AppPalette.cardShadow,
              ),
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  color: AppPalette.cardSurface,
                  borderRadius: BorderRadius.circular(27),
                  border: Border.all(
                    color: AppPalette.subtleBorder,
                    width: 1.6,
                  ),
                ),
                child: Row(
                  children: [
                    _buildNavItem(
                      index: 0,
                      label: 'Beranda',
                      activeIcon: Icons.home_rounded,
                      inactiveIcon: Icons.home_outlined,
                    ),
                    _buildNavItem(
                      index: 1,
                      label: 'Tugas',
                      activeIcon: Icons.assignment_rounded,
                      inactiveIcon: Icons.assignment_outlined,
                    ),
                    _buildNavItem(
                      index: 2,
                      label: 'Pelajaran',
                      activeIcon: Icons.menu_book_rounded,
                      inactiveIcon: Icons.menu_book_outlined,
                    ),
                    _buildNavItem(
                      index: 3,
                      label: 'Riwayat',
                      activeIcon: Icons.history_rounded,
                      inactiveIcon: Icons.history_toggle_off_rounded,
                    ),
                    _buildNavItem(
                      index: 4,
                      label: 'Profil',
                      activeIcon: Icons.person_rounded,
                      inactiveIcon: Icons.person_outline_rounded,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData activeIcon,
    required IconData inactiveIcon,
  }) {
    final isSelected = _selectedIndex == index;
    final activeColor = AppPalette.oceanBright;

    return Expanded(
      child: Semantics(
        selected: isSelected,
        button: true,
        label: label,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => _selectTab(index),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected ? activeColor : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: isSelected ? 1.1 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutBack,
                    child: Icon(
                      isSelected ? activeIcon : inactiveIcon,
                      size: 22,
                      color: isSelected
                          ? Colors.white
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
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

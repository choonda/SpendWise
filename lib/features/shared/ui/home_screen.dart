import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/ui/account_overview_screen.dart';
import '../../analytics/ui/analytics_screen.dart';
import '../../social/ui/debt_dashboard_screen.dart';
import '../../ledger/ui/quick_log_screen.dart';
import '../../analytics/providers/spending_provider.dart';
import '../services/quick_action_service.dart';
import 'dashboard_screen.dart';

// Riverpod Notifier to manage active tab index globally (Riverpod 3 compatible)
class ActiveTabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void set(int val) => state = val;
}

final activeTabProvider = NotifierProvider<ActiveTabNotifier, int>(ActiveTabNotifier.new);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final PageController _pageController;
  double _bottomBarDragDelta = 0.0;
  bool _isAnimatingTab = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: ref.read(activeTabProvider));
    // Initialize native quick actions
    WidgetsBinding.instance.addPostFrameCallback((_) {
      QuickActionService().initialize(context);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  final List<Widget> _screens = const [
    _KeepAliveTab(child: DashboardScreen()),
    _KeepAliveTab(child: AccountOverviewScreen()),
    _KeepAliveTab(child: AnalyticsScreen()),
    _KeepAliveTab(child: DebtDashboardScreen()),
  ];

  void _openQuickLogScreen() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (context, animation, secondaryAnimation) => const QuickLogScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final offsetAnimation = Tween<Offset>(
            begin: const Offset(0.0, 1.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ));
          return SlideTransition(position: offsetAnimation, child: child);
        },
      ),
    );
  }

  void _resetAnalyticsIfNeeded() {
    ref.read(calendarFocusedDayProvider.notifier).resetToToday();
    ref.read(selectedMonthProvider.notifier).resetToCurrentMonth();
  }

  void _onPageChanged(int index) {
    if (_isAnimatingTab) return;
    HapticFeedback.selectionClick();
    if (index == 2) {
      _resetAnalyticsIfNeeded();
    }
    if (ref.read(activeTabProvider) != index) {
      ref.read(activeTabProvider.notifier).set(index);
    }
  }

  Future<void> _animateToTab(int index) async {
    if (!_pageController.hasClients) return;
    final currentPage = _pageController.page?.round() ?? 0;
    if (currentPage == index) return;
    _isAnimatingTab = true;
    try {
      await _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } finally {
      _isAnimatingTab = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(activeTabProvider, (previous, next) {
      if (previous != next) {
        if (next == 2) {
          _resetAnalyticsIfNeeded();
        }
        _animateToTab(next);
      }
    });

    return Scaffold(
      extendBody: true, // Allows the body to flow behind the transparent/floating nav bar
      body: Stack(
        children: [
          // Swipeable main tabs (preserves scroll positions via _KeepAliveTab)
          PageView(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            physics: const BouncingScrollPhysics(),
            children: _screens,
          ),

          // Floating Bottom Navigation Bar (swipe up from bottom opens Add Transaction)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: GestureDetector(
              key: const Key('bottom_nav_swipe_zone'),
              behavior: HitTestBehavior.translucent,
              onVerticalDragStart: (_) {
                _bottomBarDragDelta = 0.0;
              },
              onVerticalDragUpdate: (details) {
                _bottomBarDragDelta += details.delta.dy;
              },
              onVerticalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0.0;
                if (_bottomBarDragDelta < -28.0 || velocity < -250.0) {
                  _openQuickLogScreen();
                }
                _bottomBarDragDelta = 0.0;
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Container(
                  height: 76,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(36),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(36),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Subtle swipe-up cue pill
                          Container(
                            width: 28,
                            height: 3,
                            margin: const EdgeInsets.only(top: 5, bottom: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD1D5DB),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                // Tab 0: Home
                                _buildNavItem(
                                  index: 0,
                                  icon: Icons.home_rounded,
                                  activeColor: const Color(0xFF1968C3),
                                  ref: ref,
                                ),
                                // Tab 1: Wallet / Accounts
                                _buildNavItem(
                                  index: 1,
                                  icon: Icons.account_balance_wallet_rounded,
                                  activeColor: const Color(0xFF1968C3),
                                  ref: ref,
                                ),

                                // Center: Floating Action Plus Button
                                GestureDetector(
                                  onTap: _openQuickLogScreen,
                                  child: Container(
                                    height: 50,
                                    width: 50,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF1968C3), // Primary accent color
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.add,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                ),

                                // Tab 2: Analytics
                                _buildNavItem(
                                  index: 2,
                                  icon: Icons.bar_chart_rounded,
                                  activeColor: const Color(0xFF1968C3),
                                  ref: ref,
                                ),
                                // Tab 3: Social Debt Tracker
                                _buildNavItem(
                                  index: 3,
                                  icon: Icons.people_alt_rounded,
                                  activeColor: const Color(0xFF1968C3),
                                  ref: ref,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required Color activeColor,
    required WidgetRef ref,
  }) {
    final currentIndex = ref.watch(activeTabProvider);
    final isActive = currentIndex == index;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        if (index == 2) {
          _resetAnalyticsIfNeeded();
        }
        ref.read(activeTabProvider.notifier).set(index);
      },
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Icon(
          icon,
          color: isActive ? activeColor : const Color(0xFF9CA3AF),
          size: 26,
        ),
      ),
    );
  }
}

class _KeepAliveTab extends StatefulWidget {
  final Widget child;
  const _KeepAliveTab({required this.child});

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RepaintBoundary(child: widget.child);
  }
}

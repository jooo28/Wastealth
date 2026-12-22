import 'package:flutter/material.dart';
import '../home/home_screen.dart';
import '../orders/orders_screen.dart';
import '../profile/profile_screen.dart';
import '../spaces/campus_spaces.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});
  @override State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int currentIndex = 0;
  final List<int> _tabHistory = [];
  late final List<Widget> _screens = [
    HomeScreen(onTabChange: _changeTab),
    CampusMarketplace(onBack: _goBackTab),
    CampusSpacePage(space: campusSpaces[1], onBack: _goBackTab),
    OrdersScreen(onBack: _goBackTab),
    ProfileScreen(onBack: _goBackTab),
  ];
  final Set<int> _visited = {0};
  void _changeTab(int index) {
    if (index < 0 || index >= _screens.length || index == currentIndex) return;
    setState(() {
      if (index == 0) { _tabHistory.clear(); } else { _tabHistory.add(currentIndex); }
      currentIndex = index;
      _visited.add(index);
    });
  }
  void _goBackTab() {
    if (currentIndex == 0) return;
    setState(() { currentIndex = _tabHistory.isEmpty ? 0 : _tabHistory.removeLast(); });
  }
  @override Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final height = scale > 1.3 ? 76.0 : 65.0;
    const items = <(String,String,IconData,IconData)>[
      ('Home','হোম',Icons.home_outlined,Icons.home_rounded),
      ('Market','মার্কেট',Icons.grid_view_outlined,Icons.grid_view_rounded),
      ('Sell','বিক্রি',Icons.add_rounded,Icons.add_rounded),
      ('Orders','অর্ডার',Icons.receipt_long_outlined,Icons.receipt_long_rounded),
      ('Profile','প্রোফাইল',Icons.person_outline_rounded,Icons.person_rounded),
    ];
    return PopScope<Object?>(canPop: currentIndex == 0, onPopInvokedWithResult: (didPop, _) { if (!didPop && currentIndex != 0) _goBackTab(); }, child: Scaffold(
      body: IndexedStack(index: currentIndex, children: List.generate(_screens.length, (i) => TickerMode(enabled: i == currentIndex, child: _visited.contains(i) ? _screens[i] : const SizedBox.shrink()))),
      // A non-overlay bar leaves a measurable viewport for the Home hero.
      bottomNavigationBar: SafeArea(top: false, minimum: const EdgeInsets.fromLTRB(10,0,10,5), child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: scheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(height: height, child: Row(children: [
          for (var i = 0; i < items.length; i++) Expanded(child: Semantics(button: true, selected: currentIndex == i, label: campusText(context, items[i].$1, items[i].$2), child: InkWell(onTap: () => _changeTab(i), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedContainer(duration: const Duration(milliseconds: 180), width: i == 2 ? 35 : 41, height: 31, decoration: BoxDecoration(color: i == 2 ? scheme.primary : currentIndex == i ? scheme.primary.withValues(alpha: .12) : Colors.transparent, borderRadius: BorderRadius.circular(11)), child: Icon(currentIndex == i ? items[i].$4 : items[i].$3, color: i == 2 ? scheme.onPrimary : currentIndex == i ? scheme.primary : scheme.onSurfaceVariant, size: 22)),
            const SizedBox(height: 2),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 1), child: Text(campusText(context, items[i].$1, items[i].$2), maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelSmall?.copyWith(fontSize: 10, color: currentIndex == i ? scheme.primary : scheme.onSurfaceVariant, fontWeight: currentIndex == i ? FontWeight.w700 : FontWeight.w500))),
            const SizedBox(height: 3),
            AnimatedContainer(duration: const Duration(milliseconds: 180), width: currentIndex == i ? 13 : 0, height: 2, decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(4))),
          ])))),
        ])),
      )),
    ));
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'premium_home_with_bids_screen.dart';
import 'premium_search_screen.dart';
import 'premium_create_auction_screen.dart';
import 'premium_notifications_screen.dart';
import 'premium_profile_screen.dart';
import '../widgets/bottom_nav.dart';
import '../../services/auction_monitor_service.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;
  AuctionMonitorService? _monitorService;

  final _pages = const [
    PremiumHomeWithBidsScreen(),
    PremiumSearchScreen(),
    PremiumCreateAuctionScreen(),
    PremiumNotificationsScreen(),
    PremiumProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Start auction monitoring service when app is opened
    Future.microtask(() {
      _monitorService = ref.read(auctionMonitorServiceProvider);
      _monitorService?.startMonitoring();
    });
  }

  @override
  void dispose() {
    // Stop monitoring when app is closed using cached reference
    _monitorService?.stopMonitoring();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: EKSBottomNav(
        index: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

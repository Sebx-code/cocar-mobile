import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';

class MainScaffold extends StatelessWidget {
  final Widget child;
  const MainScaffold({super.key, required this.child});

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/dashboard')) { return 0; }
    if (location.startsWith('/feed') || location.startsWith('/search') || location.startsWith('/trips')) { return 1; }
    if (location.startsWith('/my-bookings') || location.startsWith('/driver-bookings')) { return 2; }
    if (location.startsWith('/messages') || location.startsWith('/conversations')) { return 3; }
    if (location.startsWith('/profile') || location.startsWith('/settings') ||
        location.startsWith('/notifications') || location.startsWith('/vehicles') ||
        location.startsWith('/wallet') || location.startsWith('/my-trips')) { return 4; }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final idx = _selectedIndex(context);

    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppTheme.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: idx,
          onTap: (i) {
            switch (i) {
              case 0: context.go('/dashboard'); break;
              case 1: context.go('/feed'); break;
              case 2:
                if (user?.role == 'admin') {
                  context.go('/driver-bookings');
                } else {
                  context.go('/my-bookings');
                }
                break;
              case 3: context.go('/messages'); break;
              case 4: context.go('/profile'); break;
            }
          },
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Accueil'),
            BottomNavigationBarItem(icon: Icon(Icons.directions_car_outlined), activeIcon: Icon(Icons.directions_car), label: 'Trajets'),
            BottomNavigationBarItem(icon: Icon(Icons.bookmark_outline), activeIcon: Icon(Icons.bookmark), label: 'Réservations'),
            BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), activeIcon: Icon(Icons.chat_bubble), label: 'Messages'),
            BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profil'),
          ],
        ),
      ),
    );
  }
}

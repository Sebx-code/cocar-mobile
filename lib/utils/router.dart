import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/trips/feed_screen.dart';
import '../screens/trips/search_screen.dart';
import '../screens/trips/trip_detail_screen.dart';
import '../screens/trips/create_trip_screen.dart';
import '../screens/trips/my_trips_screen.dart';
import '../screens/bookings/my_bookings_screen.dart';
import '../screens/bookings/driver_bookings_screen.dart';
import '../screens/wallet/wallet_screen.dart';
import '../screens/messages/messages_screen.dart';
import '../screens/messages/conversation_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/settings_screen.dart';
import '../screens/profile/notifications_screen.dart';
import '../screens/profile/vehicles_screen.dart';
import '../screens/landing_screen.dart';
import '../widgets/common/main_scaffold.dart';

GoRouter createRouter(AuthProvider authProvider) {
  return GoRouter(
    refreshListenable: authProvider,
    // Gestion des deep links entrants (custom scheme + universal links)
    onException: (context, state, router) {
      router.go('/dashboard');
    },
    redirect: (context, state) {
      final isAuth = authProvider.isAuthenticated;
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/';
      if (!isAuth && !isAuthRoute) return '/';
      if (isAuth && isAuthRoute) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, __) => const LandingScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      ShellRoute(
        builder: (context, state, child) => MainScaffold(child: child),
        routes: [
          GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
          GoRoute(path: '/feed', builder: (_, __) => const FeedScreen()),
          GoRoute(path: '/search', builder: (_, state) {
            final params = state.uri.queryParameters;
            return SearchScreen(
              initialDeparture: params['departure'],
              initialArrival: params['arrival'],
              initialDate: params['date'],
              initialSeats: params['seats'] != null ? int.tryParse(params['seats']!) : null,
            );
          }),
          GoRoute(path: '/trips/create', builder: (_, __) => const CreateTripScreen()),
          GoRoute(
            path: '/trips/:id',
            builder: (_, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              if (id == null) return const Scaffold(body: Center(child: Text('Trajet introuvable')));
              return TripDetailScreen(tripId: id);
            },
          ),
          GoRoute(path: '/my-trips', builder: (_, __) => const MyTripsScreen()),
          GoRoute(path: '/my-bookings', builder: (_, __) => const MyBookingsScreen()),
          GoRoute(path: '/driver-bookings', builder: (_, __) => const DriverBookingsScreen()),
          GoRoute(path: '/wallet', builder: (_, __) => const WalletScreen()),
          GoRoute(path: '/messages', builder: (_, __) => const MessagesScreen()),
          GoRoute(
            path: '/conversations/:id',
            builder: (_, state) => ConversationScreen(conversationId: int.parse(state.pathParameters['id']!)),
          ),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
          GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
          GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
          GoRoute(path: '/vehicles', builder: (_, __) => const VehiclesScreen()),
        ],
      ),
    ],
  );
}

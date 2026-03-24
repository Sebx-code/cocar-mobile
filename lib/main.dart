import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'services/deep_link_service.dart';
import 'services/supabase_service.dart';
import 'utils/app_theme.dart';
import 'utils/router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialiser Supabase (URL + AnonKey définis dans SupabaseConfig)
  // authCallbackUrlHostname intercepte io.supabase.cocar://login-callback
  await SupabaseService.initialize();

  // Initialiser le service de deep links (écoute les auth events Supabase :
  // password recovery, magic link, OAuth callback)
  DeepLinkService().init();

  // Initialiser le provider d'authentification
  final authProvider = AuthProvider();
  await authProvider.init();

  runApp(CoCarApp(authProvider: authProvider));
}

class CoCarApp extends StatelessWidget {
  final AuthProvider authProvider;
  const CoCarApp({super.key, required this.authProvider});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: authProvider,
      child: Builder(
        builder: (context) {
          final router = createRouter(authProvider);
          return MaterialApp.router(
            title: 'CoCar',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.darkTheme,
            routerConfig: router,
          );
        },
      ),
    );
  }
}

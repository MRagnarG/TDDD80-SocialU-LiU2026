// Configures providers, routing, and app-wide theme before rendering SocialU.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:socialu/providers/auth_provider.dart';
import 'package:socialu/providers/event_provider.dart';
import 'package:socialu/providers/message_provider.dart';
import 'package:socialu/providers/theme_provider.dart';
import 'package:socialu/router/app_router.dart';
import 'package:socialu/theme/app_theme.dart';

import 'package:socialu/providers/user_provider.dart';

/// Starts Flutter before mounting the provider-backed SocialU application.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MyApp());
}

/// Application root that registers shared state, routing, and color themes.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        // Holds the selected light/dark mode so every route rebuilds together.
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        // GoRouter is Listenable, so it must use a listenable-aware provider.
        ListenableProvider<GoRouter>(
          create: (context) => createRouter(context.read<AuthProvider>()),
          dispose: (_, router) => router.dispose(),
        ),
        ChangeNotifierProvider(create: (_) => EventProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => MessageProvider()),
      ],
      child: Builder(
        builder: (context) {
          final router = context.read<GoRouter>();
          final themeProvider = context.watch<ThemeProvider>();

          return MaterialApp.router(
            title: 'SocialU',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeProvider.themeMode,
            routerConfig: router,
          );
        },
      ),
    );
  }
}

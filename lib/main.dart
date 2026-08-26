import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_colors.dart';
import 'core/constants/app_config.dart';
import 'core/constants/app_theme.dart';
import 'core/network/turso_client.dart';
import 'providers/auth_provider.dart';
import 'providers/call_provider.dart';
import 'providers/theme_provider.dart';
import 'services/auth_service.dart';
import 'services/call_service.dart';
import 'services/storage_service.dart';
import 'views/auth/admin_setup_screen.dart';
import 'views/auth/login_screen.dart';
import 'views/calls/active_calls_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize local persistent storage
  final storageService = await StorageService.init();

  // 2. Initialize Turso LibSQL Database Client
  final tursoClient = TursoClient();

  // 3. Ensure Turso SQLite database schema (tables & indexes) exists
  try {
    await tursoClient.initializeSchema();
  } catch (e) {
    debugPrint('Turso schema initialization notice: $e');
  }

  // 4. Initialize Core Services
  final authService = AuthService(tursoClient);
  final callService = CallService(tursoClient);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider(storageService)),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService, storageService)..initializeAuth(),
        ),
        ChangeNotifierProvider(create: (_) => CallProvider(callService)),
      ],
      child: const CallManagementApp(),
    ),
  );
}

class CallManagementApp extends StatelessWidget {
  const CallManagementApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider.themeMode,
      home: const AuthGate(),
    );
  }
}

/// Dynamic gate that directs user to:
/// 1. Splash / Loading Screen (while verifying database and session)
/// 2. AdminSetupScreen (if no admin user exists in the Turso database yet)
/// 3. ActiveCallsScreen (if user has active saved session)
/// 4. LoginScreen (if user needs to authenticate)
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 1. App Startup / Checking Session
    if (auth.isCheckingInitialState) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.primary,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  size: 40,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              const CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
              ),
              const SizedBox(height: 16),
              const Text(
                'Connecting to Call Messenger...',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 2. No Admin Account Exists -> Guide to Admin Registration
    if (!auth.hasAdminInDatabase) {
      return const AdminSetupScreen();
    }

    // 3. User Logged In -> Main WhatsApp Active Calls Screen
    if (auth.isAuthenticated) {
      return const ActiveCallsScreen();
    }

    // 4. Not Logged In -> Login Screen
    return const LoginScreen();
  }
}

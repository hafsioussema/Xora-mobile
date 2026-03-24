import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'services/local_storage_service.dart';
import 'services/api_service.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'screens/entry_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'theme/app_theme.dart';
import 'features/contract/presentation/generate_screen.dart';
import 'screens/history/contract_history_screen.dart';
import 'screens/audit/security_audit_screen.dart';
import 'screens/migration/cross_chain_migration_screen.dart';

import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  // Initialiser les services
  final storageService = LocalStorageService();
  await storageService.init();

  // Configurer le service API
  ApiService().setStorageService(storageService);

  runApp(
    ProviderScope(
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthViewModel()..init(),
          ),
        ],
        child: const MyApp(),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PromptChain',
      theme: AppTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      home: Consumer<AuthViewModel>(
        builder: (context, authViewModel, _) {
          if (authViewModel.isLoading) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: AppTheme.neonCyan),
              ),
            );
          }

          if (authViewModel.isAuthenticated) {
            return DashboardScreen(
              onLogout: () async {
                await authViewModel.logout();
              },
            );
          }

          return LoginScreen(
            onNavigateToRegister: () => Navigator.pushNamed(context, '/register'),
            onLoginSuccess: () {}, // Consumer will handle switch to Dashboard
          );
        },
      ),
      routes: {
        '/login': (context) => LoginScreen(
          onNavigateToRegister: () => Navigator.pushNamed(context, '/register'),
          onLoginSuccess: () => Navigator.pushReplacementNamed(context, '/smart-contract'),
        ),
        '/register': (context) => const RegisterScreen(),
        '/smart-contract': (context) => const GenerateScreen(),
        '/history': (context) => const ContractHistoryScreen(),
        '/audit': (context) => const SecurityAuditScreen(),
        '/migrate': (context) => const CrossChainMigrationScreen(),
      },
    );
  }
}

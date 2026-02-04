import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/local_storage_service.dart';
import 'services/api_service.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialiser les services
  final storageService = LocalStorageService();
  await storageService.init();

  // Configurer le service API
  ApiService().setStorageService(storageService);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthViewModel()..init(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PromptChain',
      theme: ThemeData(
        useMaterial3: true,
        primarySwatch: Colors.blue,
        primaryColor: const Color(0xFF2563EB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF2563EB),
          elevation: 0,
        ),
      ),
      home: Consumer<AuthViewModel>(
        builder: (context, authViewModel, _) {
          if (authViewModel.isLoading) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (authViewModel.isAuthenticated) {
            return DashboardScreen(
              onLogout: () {
                authViewModel.logout();
              },
            );
          }

          return AuthRouter(authViewModel: authViewModel);
        },
      ),
    );
  }
}

class AuthRouter extends StatefulWidget {
  final AuthViewModel authViewModel;

  const AuthRouter({
    Key? key,
    required this.authViewModel,
  }) : super(key: key);

  @override
  State<AuthRouter> createState() => _AuthRouterState();
}

class _AuthRouterState extends State<AuthRouter> {
  int _currentPage = 0;

  @override
  Widget build(BuildContext context) {
    return PageView(
      onPageChanged: (index) => setState(() => _currentPage = index),
      children: [
        LoginScreen(
          onNavigateToRegister: () {
            _pageViewController.nextPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          },
          onLoginSuccess: () {
            // Navigation sera gérée par l'état du ViewModel
          },
        ),
        RegisterScreen(
          onNavigateToLogin: () {
            _pageViewController.previousPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          },
          onRegisterSuccess: () {
            // Navigation sera gérée par l'état du ViewModel
          },
        ),
      ],
      controller: _pageViewController,
    );
  }

  late PageController _pageViewController = PageController();

  @override
  void dispose() {
    _pageViewController.dispose();
    super.dispose();
  }
}

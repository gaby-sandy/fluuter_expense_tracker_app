import 'package:material_ui/material_ui.dart';

import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

import './services/auth_service.dart';
import './services/card_api_service.dart';
import './services/expense_api_service.dart';

import './screen/LoginScreen/login_screen.dart';
import './screen/CardScreen/card_screen.dart';

import './widgets/expenses.dart';

// ==========================================
// CONFIGURAÇÃO DA API
// ==========================================

String get baseUrl {
  const configured = String.fromEnvironment('API_BASE_URL');

  if (configured.isNotEmpty) {
    return configured;
  }

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:3000';
  }

  return 'http://127.0.0.1:3000';
}

// ==========================================
// INICIALIZAÇÃO
// ==========================================

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final authService = AuthService(baseUrl: baseUrl);

  final cardApiService = CardApiService(
    baseUrl: baseUrl,
    authService: authService,
  );

  final expensesApiService = ExpensesApiService(
    baseUrl: baseUrl,
    authService: authService,
  );

  runApp(
    ExpenseTrackerApp(
      authService: authService,
      cardApiService: cardApiService,
      expensesApiService: expensesApiService,
    ),
  );
}

// ==========================================
// APLICATIVO
// ==========================================

class ExpenseTrackerApp extends StatelessWidget {
  final AuthService authService;
  final CardApiService cardApiService;
  final ExpensesApiService expensesApiService;

  const ExpenseTrackerApp({
    super.key,
    required this.authService,
    required this.cardApiService,
    required this.expensesApiService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expense Tracker',

      debugShowCheckedModeBanner: false,

      themeMode: ThemeMode.system,

      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.light,
        ),
      ),

      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
      ),

      home: AuthGate(
        authService: authService,
        cardApiService: cardApiService,
        expensesApiService: expensesApiService,
      ),
    );
  }
}

// ==========================================
// CONTROLE DE AUTENTICAÇÃO
// ==========================================

class AuthGate extends StatefulWidget {
  final AuthService authService;
  final CardApiService cardApiService;
  final ExpensesApiService expensesApiService;

  const AuthGate({
    super.key,
    required this.authService,
    required this.cardApiService,
    required this.expensesApiService,
  });

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _isLoading = true;
  bool _isAuthenticated = false;
  bool _endingSession = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authenticated = await widget.authService.isAuthenticated();

      if (!mounted) return;

      setState(() {
        _isAuthenticated = authenticated;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isAuthenticated = false;
        _error = 'Não foi possível conectar ao servidor.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onLoginSuccess() {
    if (!mounted) return;

    setState(() {
      _isAuthenticated = true;
      _error = null;
    });
  }

  Future<void> _onSessionExpired() async {
    await _endSession(remoteLogout: false);
  }

  Future<void> _logout() async {
    await _endSession(remoteLogout: true);
  }

  Future<void> _endSession({required bool remoteLogout}) async {
    if (_endingSession || !mounted) return;

    setState(() {
      _endingSession = true;
      _isLoading = true;
      _isAuthenticated = false;
      _error = null;
    });

    String? warning;

    try {
      if (remoteLogout) {
        await widget.authService.logout();
      } else {
        await widget.authService.clearSession();
      }
    } catch (_) {
      try {
        await widget.authService.clearSession();

        if (remoteLogout) {
          warning =
              'Sessão local encerrada. Não foi possível '
              'confirmar o logout no servidor.';
        }
      } catch (_) {
        warning = 'Não foi possível limpar o armazenamento seguro.';
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAuthenticated = false;
          _isLoading = false;
          _endingSession = false;
        });

        if (warning != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(warning)));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text('Verificando sessão...'),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 64),

                const SizedBox(height: 16),

                Text(_error!, textAlign: TextAlign.center),

                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: _checkSession,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!_isAuthenticated) {
      return LoginScreen(
        authService: widget.authService,
        onLoginSuccess: _onLoginSuccess,
      );
    }

    // Agora retornamos a HomeScreen,
    // e não somente a CardsScreen.

    return HomeScreen(
      expensesApiService: widget.expensesApiService,
      cardApiService: widget.cardApiService,
      onSessionExpired: _onSessionExpired,
      onLogout: _logout,
    );
  }
}

// ==========================================
// TELA PRINCIPAL E NAVEGAÇÃO
// ==========================================

class HomeScreen extends StatefulWidget {
  final ExpensesApiService expensesApiService;
  final CardApiService cardApiService;

  final VoidCallback onSessionExpired;
  final VoidCallback onLogout;

  const HomeScreen({
    super.key,
    required this.expensesApiService,
    required this.cardApiService,
    required this.onSessionExpired,
    required this.onLogout,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();

    _screens = [
      Expenses(
        service: widget.expensesApiService,
        onSessionExpired: widget.onSessionExpired,
        onLogout: widget.onLogout,
      ),

      CardsScreen(
        apiService: widget.cardApiService,
        onSessionExpired: widget.onSessionExpired,
        onLogout: widget.onLogout,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _screens),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,

        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wallet_outlined),
            selectedIcon: Icon(Icons.wallet),
            label: 'Despesas',
          ),

          NavigationDestination(
            icon: Icon(Icons.credit_card_outlined),
            selectedIcon: Icon(Icons.credit_card),
            label: 'Cartões',
          ),
        ],
      ),
    );
  }
}

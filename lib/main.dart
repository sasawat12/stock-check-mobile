import 'package:material_ui/material_ui.dart';
import 'package:stock_check_mobile/models/stock_models.dart';
import 'package:stock_check_mobile/screens/login_screen.dart';
import 'package:stock_check_mobile/screens/movement_history_screen.dart';
import 'package:stock_check_mobile/screens/stock_list_screen.dart';
import 'package:stock_check_mobile/services/api_service.dart';

void main() {
  runApp(const StockCheckApp());
}

class StockCheckApp extends StatelessWidget {
  const StockCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stock Check Mobile',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final ApiService _apiService = ApiService();
  UserSession? _session;
  bool _checkingSession = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final saved = await _apiService.getSavedSession();
    if (!mounted) return;
    setState(() {
      _session = saved;
      _checkingSession = false;
    });
  }

  void _handleLoginSuccess(UserSession session) {
    setState(() {
      _session = session;
    });
  }

  Future<void> _handleLogout() async {
    await _apiService.logout();
    if (!mounted) return;
    setState(() {
      _session = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final session = _session;
    if (session == null) {
      return LoginScreen(
        apiService: _apiService,
        onLoginSuccess: _handleLoginSuccess,
      );
    }

    return StockListScreen(
      apiService: _apiService,
      session: session,
      onLogout: _handleLogout,
      onOpenHistory: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MovementHistoryScreen(
              apiService: _apiService,
              onUnauthorized: _handleLogout,
            ),
          ),
        );
      },
    );
  }
}
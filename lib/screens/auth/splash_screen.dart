import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  void _checkAuth() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    await userProvider.loadUser();

    if (!mounted) return;

    if (userProvider.user != null) {
      // Role-based redirect
      switch (userProvider.user!.role) {
        case 'ADMIN':
          Navigator.pushReplacementNamed(context, '/admin');
          break;
        case 'KITCHEN':
          Navigator.pushReplacementNamed(context, '/kitchen');
          break;
        case 'WAREHOUSE':
          Navigator.pushReplacementNamed(context, '/warehouse');
          break;
        default:
          Navigator.pushReplacementNamed(context, '/login');
      }
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

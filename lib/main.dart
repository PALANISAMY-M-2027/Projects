import 'package:flutter/material.dart';
import 'package:pdl/core/theme.dart';
import 'package:pdl/providers/inventory_provider.dart';
import 'package:pdl/screens/admin/reports_screen.dart';
import 'package:pdl/screens/common/profile_screen.dart';
import 'package:pdl/screens/packing/packing_screen.dart';
import 'package:provider/provider.dart';
import 'providers/user_provider.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/warehouse/warehouse_screen.dart';
import 'screens/kitchen/kitchen_screen.dart';
import 'screens/customer/customer_order_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Candy Inventory',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/admin': (context) => const AdminDashboard(),
        '/warehouse': (context) => const WarehouseScreen(),
        '/kitchen': (context) => const KitchenScreen(),
        '/reports': (context) => const ReportsScreen(),
        '/packing': (context) => const PackingScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/place-order': (context) => const CustomerOrderScreen(),
      },
    );
  }
}

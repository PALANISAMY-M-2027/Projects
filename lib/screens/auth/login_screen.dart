import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../providers/user_provider.dart';
import '../../models/user_model.dart';
import '../../widgets/custom_textfield.dart';
import '../../core/constants.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;

  void _login() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService().post({
        "action": "login",
        "email": _emailCtrl.text,
        "password": _passCtrl.text,
      });

      if (res['status'] == 'success') {
        // Handle both possible structures: directly in res, or inside 'data'
        final userData =
            res['user'] ??
            (res['data'] != null && res['data'] is Map
                ? res['data']['user'] ?? res['data']
                : null);

        if (userData == null) {
          throw Exception("Login succeeded but user data not found.");
        }

        final user = User.fromJson(
          userData is Map<String, dynamic>
              ? userData
              : Map<String, dynamic>.from(userData),
        );
        // Ensure email isn't empty if model fallback didn't work
        final finalUser = User(
          id: user.id,
          name: user.name,
          role: user.role,
          email: user.email.isEmpty ? _emailCtrl.text : user.email,
        );

        if (!mounted) return;
        Provider.of<UserProvider>(context, listen: false).setUser(finalUser);

        // Redirect based on role
        if (finalUser.role == 'ADMIN') {
          Navigator.pushReplacementNamed(context, '/admin');
        } else if (finalUser.role == 'KITCHEN') {
          Navigator.pushReplacementNamed(context, '/kitchen');
        } else if (finalUser.role == 'CUSTOMER') {
          Navigator.pushReplacementNamed(context, '/place-order');
        } else {
          Navigator.pushReplacementNamed(context, '/warehouse');
        }
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(res['message'])));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.amber[50],
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.local_shipping,
                size: 80,
                color: AppConstants.secondaryColor,
              ),
              const SizedBox(height: 20),
              const Text(
                "Candy Inventory",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 40),
              CustomTextField(label: "Email", controller: _emailCtrl),
              CustomTextField(
                label: "Password",
                controller: _passCtrl,
                isPassword: true,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.primaryColor,
                  ),
                  onPressed: _loading ? null : _login,
                  child: _loading
                      ? const CircularProgressIndicator()
                      : const Text("LOGIN"),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account?"),
                  TextButton(
                    onPressed: () {
                      Navigator.pushNamed(context, '/signup');
                    },
                    child: const Text(
                      "Sign Up",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

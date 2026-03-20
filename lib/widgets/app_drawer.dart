import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../core/constants.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<UserProvider>(context).user;

    return Drawer(
      child: ListView(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: AppConstants.secondaryColor),
            accountName: Text(user?.name ?? "Staff"),
            accountEmail: Text(user?.role ?? "Role"),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: AppConstants.primaryColor,
              child: Icon(Icons.person, color: Colors.white),
            ),
          ),
          if (user?.role == 'CUSTOMER') ...[
            ListTile(
              leading: const Icon(Icons.shopping_cart),
              title: const Text("Place Order"),
              onTap: () =>
                  Navigator.pushReplacementNamed(context, '/place-order'),
            ),
          ],
          if (user?.role != 'CUSTOMER') ...[
            if (user?.role == 'ADMIN') ...[
              ListTile(
                leading: const Icon(Icons.dashboard),
                title: const Text("Dashboard"),
                onTap: () => Navigator.pushReplacementNamed(context, '/admin'),
              ),
            ],
            ListTile(
              leading: const Icon(Icons.warehouse),
              title: const Text("Warehouse"),
              onTap: () =>
                  Navigator.pushReplacementNamed(context, '/warehouse'),
            ),
            ListTile(
              leading: const Icon(Icons.soup_kitchen),
              title: const Text("Kitchen"),
              onTap: () => Navigator.pushReplacementNamed(context, '/kitchen'),
            ),
            ListTile(
              leading: const Icon(Icons.inventory_2),
              title: const Text("Packing Area"),
              onTap: () => Navigator.pushReplacementNamed(context, '/packing'),
            ),
          ],
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Logout"),
            onTap: () {
              Provider.of<UserProvider>(context, listen: false).logout();
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}

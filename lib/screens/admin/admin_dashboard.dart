import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/api_service.dart';
import '../../providers/inventory_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../core/constants.dart';
import '../../models/order_model.dart';
import 'manage_users_screen.dart';
import 'history_screen.dart';
import '../packing/packing_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final ApiService _api = ApiService();
  Map<String, dynamic> _stats = {
    "totalStock": 0.0,
    "totalProduction": 0.0,
    "highVarianceCount": 0,
    "totalBatches": 0,
  };
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final user = Provider.of<UserProvider>(context, listen: false).user;
      if (user != null && user.role != 'ADMIN') {
        if (user.role == 'CUSTOMER') {
          Navigator.pushReplacementNamed(context, '/place-order');
        } else if (user.role == 'KITCHEN') {
          Navigator.pushReplacementNamed(context, '/kitchen');
        } else {
          Navigator.pushReplacementNamed(context, '/warehouse');
        }
        return;
      }
      _loadData();
    });
  }

  void _loadData() async {
    final inventory = Provider.of<InventoryProvider>(context, listen: false);
    await inventory.fetchMaterials();
    await inventory.fetchOrders();

    final res = await _api.post({"action": "get_dashboard_stats"});
    if (res['status'] == 'success') {
      if (!mounted) return;
      setState(() {
        _stats = res['data'];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventory = Provider.of<InventoryProvider>(context);
    final lowStockItems = inventory.materials
        .where((m) => m.currentStock < 10)
        .toList();

    double totalStock = 0;
    double totalProduction = 0;

    for (var m in inventory.materials) {
      if (m.type == 'RAW') {
        totalStock += m.currentStock;
      } else if (m.type == 'SEMI') {
        totalProduction += m.currentStock;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        backgroundColor: AppConstants.primaryColor,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      drawer: const AppDrawer(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 0. Alerts Section (Low Stock)
                  if (lowStockItems.isNotEmpty)
                    Card(
                      color: Colors.red[50],
                      margin: const EdgeInsets.only(bottom: 20),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: const [
                                Icon(Icons.warning, color: Colors.red),
                                SizedBox(width: 10),
                                Text(
                                  "LOW STOCK ALERTS",
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(color: Colors.red),
                            ...lowStockItems.map(
                              (m) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  "• ${m.name} is low: ${m.currentStock} Kg remaining",
                                  style: const TextStyle(color: Colors.red),
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => MaterialHistoryScreen(
                                        materialId: m.id,
                                        materialName: m.name,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // 1. KPI Cards
                  Row(
                    children: [
                      _kpiCard(
                        "Total Stock",
                        "${totalStock.toStringAsFixed(1)} Kg",
                        Colors.green,
                      ),
                      const SizedBox(width: 10),
                      _kpiCard(
                        "Production",
                        "${totalProduction.toStringAsFixed(1)} Kg",
                        Colors.orange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 2. Orders Section
                  const Text(
                    "Recent Orders & Routing",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  inventory.orders.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            "No active orders found.",
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: inventory.orders.length,
                          itemBuilder: (context, index) {
                            final order = inventory.orders[index];
                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: _getStatusColor(
                                    order.status,
                                  ).withOpacity(0.1),
                                  child: Icon(
                                    order.status == OrderStatus.REQUESTED
                                        ? Icons.new_releases
                                        : Icons.assignment,
                                    color: _getStatusColor(order.status),
                                  ),
                                ),
                                title: Text(
                                  order.productName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      "${order.quantity} Kg/L",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      order.status.name,
                                      style: TextStyle(
                                        color: _getStatusColor(order.status),
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Text(
                                  "Customer: ${order.customerId}\nFulfillment: ${order.issuedQuantity}/${order.quantity}",
                                ),
                                isThreeLine: true,
                                onTap: () => _showRoutingDialog(context, order),
                              ),
                            );
                          },
                        ),

                  const SizedBox(height: 20),
                  const Divider(),
                  const Text(
                    "Production vs Issues (Last 30 Days)",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(
                    height: 200,
                    child: PieChart(
                      PieChartData(
                        sections: [
                          PieChartSectionData(
                            value:
                                ((_stats['totalBatches'] ?? 0) -
                                        (_stats['highVarianceCount'] ?? 0))
                                    .toDouble(),
                            color: Colors.green,
                            title: 'Good',
                            radius: 50,
                          ),
                          PieChartSectionData(
                            value: (_stats['highVarianceCount'] ?? 0)
                                .toDouble(),
                            color: Colors.red,
                            title: 'Issues',
                            radius: 50,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                  const Divider(),
                  const Text(
                    "Management Operations",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  // 3. Action Buttons
                  _actionTile(
                    "Manage Employees",
                    Icons.people,
                    Colors.purple,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ManageUsersScreen(),
                      ),
                    ),
                  ),
                  _actionTile(
                    "Packing Area",
                    Icons.inventory_2,
                    Colors.orange,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PackingScreen()),
                    ),
                  ),
                  _actionTile(
                    "View Logs / Reports",
                    Icons.analytics,
                    Colors.blue,
                    () => Navigator.pushNamed(context, '/reports'),
                  ),
                ],
              ),
            ),
    );
  }

  void _showRoutingDialog(BuildContext context, Order order) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Process Order: ${order.productName}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Quantity: ${order.quantity} Kg/L"),
            Text("Customer ID: ${order.customerId}"),
            const SizedBox(height: 20),
            const Text("Route to department:"),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("CANCEL"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () {
              Provider.of<InventoryProvider>(
                context,
                listen: false,
              ).routeOrder(order.id, OrderStatus.KITCHEN);
              Navigator.pop(ctx);
            },
            child: const Text("KITCHEN"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () {
              Provider.of<InventoryProvider>(
                context,
                listen: false,
              ).routeOrder(order.id, OrderStatus.PACKING);
              Navigator.pop(ctx);
            },
            child: const Text("PACKING"),
          ),
          OutlinedButton(
            onPressed: () {
              Provider.of<InventoryProvider>(
                context,
                listen: false,
              ).processOrder(order);
              Navigator.pop(ctx);
            },
            child: const Text("AUTO-ROUTE"),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.REQUESTED:
        return Colors.blue;
      case OrderStatus.PACKING:
        return Colors.green;
      case OrderStatus.SHORTAGE:
        return Colors.red;
      case OrderStatus.KITCHEN:
        return Colors.orange;
      case OrderStatus.COMPLETED:
        return Colors.teal;
    }
    return Colors.grey;
  }

  Widget _kpiCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(title, style: TextStyle(color: color)),
          ],
        ),
      ),
    );
  }

  Widget _actionTile(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color,
          child: Icon(icon, color: Colors.white),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../core/constants.dart';
import '../../widgets/app_drawer.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _api = ApiService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  // Helper to fetch data
  Future<List<dynamic>> _fetchData(String action) async {
    final res = await _api.post({"action": action});
    if (res['status'] == 'success') {
      return res['data'];
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Inventory Balance"),
        backgroundColor: AppConstants.primaryColor,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: "Raw Material Balance", icon: Icon(Icons.warehouse)),
            Tab(text: "Production Logs", icon: Icon(Icons.history)),
          ],
        ),
      ),
      drawer: const AppDrawer(),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: Raw Materials Stock
          _buildStockBalance(),
          // TAB 2: Production History
          _buildProductionLog(),
        ],
      ),
    );
  }

  Widget _buildStockBalance() {
    return FutureBuilder(
      future: _fetchData("get_raw_materials"),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || (snapshot.data as List).isEmpty) {
          return const Center(child: Text("No stock data"));
        }

        final data = snapshot.data as List;
        return ListView.builder(
          padding: const EdgeInsets.all(10),
          itemCount: data.length,
          itemBuilder: (context, index) {
            final item = data[index];
            final stock =
                double.tryParse(item['Current_Stock_Kg'].toString()) ?? 0;

            // Logic: Red if stock is low (< 20kg), Green otherwise
            final isLow = stock < 20;

            return Card(
              color: isLow ? Colors.red[50] : Colors.white,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isLow ? Colors.red : Colors.green,
                  child: const Icon(Icons.inventory, color: Colors.white),
                ),
                title: Text(
                  item['Name'],
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: isLow
                    ? const Text(
                        "⚠️ Low Stock Alert",
                        style: TextStyle(color: Colors.red),
                      )
                    : const Text("Stock Healthy"),
                trailing: Text(
                  "$stock Kg",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildProductionLog() {
    return FutureBuilder(
      future: _fetchData("get_production_history"),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || (snapshot.data as List).isEmpty) {
          return const Center(child: Text("No history"));
        }

        final data = snapshot.data as List;
        // Show newest first
        final reversedData = data.reversed.toList();

        return ListView.builder(
          padding: const EdgeInsets.all(10),
          itemCount: reversedData.length,
          itemBuilder: (context, index) {
            final item = reversedData[index];
            return Card(
              child: ListTile(
                title: Text("Batch: ${item['Batch_ID']}"),
                subtitle: Text(
                  "Expected: ${item['Expected_Output']}kg | Actual: ${item['Actual_Output']}kg",
                ),
                trailing: Text(
                  "${item['Variance_%']}",
                  style: TextStyle(
                    color: item['Variance_%'].toString().contains('-')
                        ? Colors.red
                        : Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../models/order_model.dart';
import '../admin/history_screen.dart';

class WarehouseScreen extends StatefulWidget {
  const WarehouseScreen({super.key});

  @override
  State<WarehouseScreen> createState() => _WarehouseScreenState();
}

class _WarehouseScreenState extends State<WarehouseScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _qtyCtrl = TextEditingController();
  final _detailsCtrl = TextEditingController(); // Supplier or Consumer
  String? _selectedMaterial;
  String? _selectedOrder;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    Future.microtask(() {
      final user = Provider.of<UserProvider>(context, listen: false).user;
      if (user != null && user.role == 'CUSTOMER') {
        Navigator.pushReplacementNamed(context, '/place-order');
        return;
      }
      final inventory = Provider.of<InventoryProvider>(context, listen: false);
      inventory.fetchMaterials();
      inventory.fetchOrders();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _qtyCtrl.dispose();
    _detailsCtrl.dispose();
    super.dispose();
  }

  void _updateStock(String type) async {
    final inventory = Provider.of<InventoryProvider>(context, listen: false);
    final user = Provider.of<UserProvider>(context, listen: false).user;

    if (_selectedMaterial == null || _qtyCtrl.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please fill all fields")));
      return;
    }

    bool success = await inventory.updateStock(
      _selectedMaterial!,
      type,
      double.parse(_qtyCtrl.text),
      user?.id ?? "0",
      supplier: type == "IN" ? _detailsCtrl.text : null,
      consumer: type == "OUT" ? _detailsCtrl.text : null,
      orderId: type == "OUT" ? _selectedOrder : null,
    );

    if (success) {
      _qtyCtrl.clear();
      _detailsCtrl.clear();
      if (!mounted) return;
      setState(() {
        _selectedOrder = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Stock Updated Successfully")),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Failed to update stock")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventory = Provider.of<InventoryProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Warehouse Management"),
        backgroundColor: Colors.brown[400],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              text: "STOCK IN (RECEIVE)",
              icon: Icon(Icons.add_shopping_cart),
            ),
            Tab(text: "STOCK OUT (ISSUE)", icon: Icon(Icons.local_shipping)),
          ],
        ),
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildForm(context, "IN", inventory),
                _buildForm(context, "OUT", inventory),
              ],
            ),
          ),
          const Divider(thickness: 2),
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Text(
              "Current Inventory Levels",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: inventory.isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: inventory.materials.length,
                    itemBuilder: (ctx, i) {
                      final m = inventory.materials[i];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.brown[100],
                          child: const Icon(
                            Icons.inventory,
                            color: Colors.brown,
                          ),
                        ),
                        title: Text(
                          m.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        trailing: Text(
                          "${m.currentStock} ${m.unit == 'LITRE' ? 'L' : 'Kg'}",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: m.currentStock < 10
                                ? Colors.red
                                : Colors.green,
                          ),
                        ),
                        subtitle: Text(
                          "Type: ${m.type} | Last updated: ${m.lastUpdated}",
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
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showAddMaterialDialog() {
    final nameCtrl = TextEditingController();
    String selectedType = 'RAW';
    String selectedUnit = 'KG';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Add New Material"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: "Material Name"),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: selectedType,
                decoration: const InputDecoration(labelText: "Category"),
                items: const [
                  DropdownMenuItem(value: 'RAW', child: Text("Raw Material")),
                  DropdownMenuItem(value: 'SEMI', child: Text("Semi-Finished")),
                  DropdownMenuItem(
                    value: 'FINISHED',
                    child: Text("Finished Good"),
                  ),
                ],
                onChanged: (v) => setDialogState(() => selectedType = v!),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: selectedUnit,
                decoration: const InputDecoration(labelText: "Unit"),
                items: const [
                  DropdownMenuItem(value: 'KG', child: Text("Kilogram (Kg)")),
                  DropdownMenuItem(value: 'LITRE', child: Text("Litre (L)")),
                ],
                onChanged: (v) => setDialogState(() => selectedUnit = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.isEmpty) return;
                final nav = Navigator.of(ctx);
                final success =
                    await Provider.of<InventoryProvider>(
                      context,
                      listen: false,
                    ).addMaterial(
                      nameCtrl.text,
                      type: selectedType,
                      unit: selectedUnit,
                    );
                nav.pop();
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Material Added")),
                  );
                }
              },
              child: const Text("Add"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    String type,
    InventoryProvider inventory,
  ) {
    final activeOrders = inventory.orders
        .where(
          (o) =>
              o.status == OrderStatus.PACKING ||
              o.status == OrderStatus.KITCHEN,
        )
        .toList();

    Order? selectedOrderObj;
    if (_selectedOrder != null) {
      try {
        selectedOrderObj = activeOrders.firstWhere(
          (o) => o.id == _selectedOrder,
        );
      } catch (e) {}
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (type == "OUT") ...[
            DropdownButtonFormField<String>(
              value: _selectedOrder,
              hint: const Text("Select Order (Optional)"),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: "Associated Order",
                prefixIcon: Icon(Icons.assignment_turned_in),
              ),
              items: activeOrders.map((o) {
                return DropdownMenuItem(
                  value: o.id,
                  child: Text("${o.productName} (${o.quantity} Kg/L)"),
                );
              }).toList(),
              onChanged: (v) => setState(() {
                _selectedOrder = v;
                // Auto-set material if matches product name
                if (v != null) {
                  final order = activeOrders.firstWhere((o) => o.id == v);
                  final mat = inventory.materials.firstWhere(
                    (m) => m.name == order.productName,
                    orElse: () => inventory.materials.first,
                  );
                  _selectedMaterial = mat.id;
                }
              }),
            ),
            const SizedBox(height: 15),
          ],
          DropdownButtonFormField<String>(
            value: _selectedMaterial,
            hint: const Text("Select Material"),
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [
              ...inventory.materials.map((m) {
                return DropdownMenuItem(value: m.id, child: Text(m.name));
              }),
              const DropdownMenuItem(
                value: "ADD_NEW",
                child: Row(
                  children: [
                    Icon(Icons.add, color: Colors.blue),
                    SizedBox(width: 8),
                    Text(
                      "Add New Item",
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            onChanged: (v) {
              if (v == "ADD_NEW") {
                _showAddMaterialDialog();
              } else {
                setState(() => _selectedMaterial = v);
              }
            },
          ),
          const SizedBox(height: 15),
          if (selectedOrderObj != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                "Requirement: ${selectedOrderObj.quantity} | Already Issued: ${selectedOrderObj.issuedQuantity}",
                style: const TextStyle(
                  color: Colors.blue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          TextField(
            controller: _qtyCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: "Quantity to ${type == 'IN' ? 'Receive' : 'Issue'}",
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.line_weight),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: _detailsCtrl,
            decoration: InputDecoration(
              labelText: type == "IN"
                  ? "Supplier Name / Ref"
                  : "Consumer / Consumed By",
              border: const OutlineInputBorder(),
              prefixIcon: Icon(type == "IN" ? Icons.business : Icons.person),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () => _updateStock(type),
              style: ElevatedButton.styleFrom(
                backgroundColor: type == "IN" ? Colors.green : Colors.orange,
              ),
              child: Text(
                type == "IN" ? "RECEIVE STOCK" : "ISSUE STOCK",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

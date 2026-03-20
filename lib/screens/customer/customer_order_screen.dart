import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../core/constants.dart';

class CustomerOrderScreen extends StatefulWidget {
  const CustomerOrderScreen({super.key});

  @override
  State<CustomerOrderScreen> createState() => _CustomerOrderScreenState();
}

class _CustomerOrderScreenState extends State<CustomerOrderScreen> {
  final _qtyCtrl = TextEditingController();
  String? _selectedProduct;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => Provider.of<InventoryProvider>(
        context,
        listen: false,
      ).fetchMaterials(),
    );
  }

  void _placeOrder() async {
    if (_selectedProduct == null || _qtyCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select product and quantity")),
      );
      return;
    }

    setState(() => _loading = true);
    final inventory = Provider.of<InventoryProvider>(context, listen: false);
    final user = Provider.of<UserProvider>(context, listen: false).user;

    bool success = await inventory.placeOrder(
      _selectedProduct!,
      double.parse(_qtyCtrl.text),
      user?.id ?? "UNKNOWN",
    );

    if (success) {
      _qtyCtrl.clear();
      setState(() => _selectedProduct = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Order Request Sent to Admin!")),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Failed to place order")));
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final inventory = Provider.of<InventoryProvider>(context);
    final finishedGoods = inventory.materials
        .where((m) => m.type == 'FINISHED')
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Place Your Order"),
        backgroundColor: AppConstants.primaryColor,
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.shopping_bag,
              size: 80,
              color: AppConstants.secondaryColor,
            ),
            const SizedBox(height: 20),
            const Text(
              "Select our premium products and place your request.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 30),
            DropdownButtonFormField<String>(
              value: _selectedProduct,
              hint: const Text("Select Product"),
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: finishedGoods.map((m) {
                return DropdownMenuItem(value: m.name, child: Text(m.name));
              }).toList(),
              onChanged: (v) => setState(() => _selectedProduct = v),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Quantity Required (Kg/L)",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.add_shopping_cart),
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _loading ? null : _placeOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        "SUBMIT ORDER REQUEST",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

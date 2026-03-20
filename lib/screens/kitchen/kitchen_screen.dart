import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../models/material_model.dart';
import '../../models/order_model.dart';

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key});

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  final List<MaterialInput> _materialInputs = [MaterialInput()];
  final _outputCtrl = TextEditingController();
  double _expected = 0.0;
  double _variance = 0.0;
  String? _selectedTargetId;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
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

  void _calculate() {
    double totalInput = 0;
    for (var input in _materialInputs) {
      totalInput += double.tryParse(input.controller.text) ?? 0;
    }

    double actual = double.tryParse(_outputCtrl.text) ?? 0;

    setState(() {
      _expected = totalInput * 0.9;
      if (_expected > 0) {
        _variance = ((actual - _expected) / _expected) * 100;
      } else {
        _variance = 0;
      }
    });
  }

  void _addMaterialField() {
    setState(() {
      _materialInputs.add(MaterialInput());
    });
  }

  void _removeMaterialField(int index) {
    if (_materialInputs.length > 1) {
      setState(() {
        _materialInputs.removeAt(index);
        _calculate();
      });
    }
  }

  void _submit() async {
    if (_expected <= 0 || _selectedTargetId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select target product and enter inputs"),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    final user = Provider.of<UserProvider>(context, listen: false).user;
    final inventory = Provider.of<InventoryProvider>(context, listen: false);

    List<Map<String, dynamic>> breakdown = _materialInputs
        .map(
          (m) => {"materialId": m.selectedMaterialId, "qty": m.controller.text},
        )
        .toList();

    try {
      bool success = await inventory.logProduction(
        _selectedTargetId!,
        _expected,
        double.parse(_outputCtrl.text),
        _variance,
        user?.id ?? "0",
        breakdown,
      );

      if (success) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Logged Successfully!")));

        for (var input in _materialInputs) {
          input.controller.clear();
        }
        _outputCtrl.clear();
        if (!mounted) return;
        setState(() {
          _materialInputs.clear();
          _materialInputs.add(MaterialInput());
          _expected = 0;
          _variance = 0;
          _selectedTargetId = null;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to log production")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventory = Provider.of<InventoryProvider>(context);
    final kitchenOrders = inventory.orders
        .where((o) => o.status == OrderStatus.KITCHEN)
        .toList();
    final semiProducts = inventory.materials
        .where((m) => m.type == 'SEMI')
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Kitchen Production"),
        backgroundColor: Colors.amber,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              inventory.fetchMaterials();
              inventory.fetchOrders();
            },
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (kitchenOrders.isNotEmpty) ...[
              const Text(
                "Active Production Requests",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: kitchenOrders.length,
                  itemBuilder: (context, index) {
                    final order = kitchenOrders[index];
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          final mat = inventory.materials.firstWhere(
                            (m) => m.name == order.productName,
                            orElse: () => inventory.materials.first,
                          );
                          _selectedTargetId = mat.id;
                        });
                      },
                      child: Card(
                        color:
                            _selectedTargetId != null &&
                                inventory.materials
                                        .firstWhere(
                                          (m) => m.id == _selectedTargetId,
                                        )
                                        .name ==
                                    order.productName
                            ? Colors.orange[100]
                            : Colors.white,
                        child: Container(
                          width: 150,
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.productName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text("Qty: ${order.quantity} Kg/L"),
                              const Spacer(),
                              const Text(
                                "Tap to Start",
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.blue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
            ],
            const Text(
              "1. Target Product",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _selectedTargetId,
              isExpanded: true,
              decoration: const InputDecoration(
                hintText: "Select Product to Produce (SEMI)",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category),
              ),
              items: semiProducts.map((m) {
                return DropdownMenuItem(
                  value: m.id,
                  child: Text(m.name, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (v) => setState(() => _selectedTargetId = v),
            ),
            const SizedBox(height: 25),
            const Text(
              "2. Raw Materials Used",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _materialInputs.length,
              itemBuilder: (context, index) {
                final selectedMat = inventory.materials.firstWhere(
                  (m) => m.id == _materialInputs[index].selectedMaterialId,
                  orElse: () => RawMaterial(
                    id: '',
                    name: '',
                    currentStock: 0,
                    lastUpdated: '',
                    type: '',
                    unit: 'KG',
                  ),
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          value: _materialInputs[index].selectedMaterialId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            hintText: "Material",
                            border: OutlineInputBorder(),
                          ),
                          items: inventory.materials
                              .where((m) => m.type == 'RAW')
                              .map((m) {
                                return DropdownMenuItem(
                                  value: m.id,
                                  child: Text(
                                    m.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              })
                              .toList(),
                          onChanged: (v) {
                            setState(() {
                              _materialInputs[index].selectedMaterialId = v;
                              _calculate();
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 1,
                        child: TextField(
                          controller: _materialInputs[index].controller,
                          decoration: InputDecoration(
                            labelText: selectedMat.unit == 'LITRE'
                                ? "Litres"
                                : "Kg",
                            border: const OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          onChanged: (v) => _calculate(),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.remove_circle,
                          color: Colors.red,
                        ),
                        onPressed: () => _removeMaterialField(index),
                      ),
                    ],
                  ),
                );
              },
            ),
            TextButton.icon(
              onPressed: _addMaterialField,
              icon: const Icon(Icons.add),
              label: const Text("Add Another Material"),
            ),
            const SizedBox(height: 20),
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        "Expected Semi-Finished Output:",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      "${_expected.toStringAsFixed(2)} Kg/L",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _outputCtrl,
              decoration: const InputDecoration(
                labelText: "Actual Semi-Finished Output",
                border: OutlineInputBorder(),
                helperText: "Enter the quantity of the target product obtained",
              ),
              keyboardType: TextInputType.number,
              onChanged: (v) => _calculate(),
            ),
            const SizedBox(height: 15),
            if (_expected > 0)
              Center(
                child: Text(
                  "Variance: ${_variance.toStringAsFixed(2)}%",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _variance.abs() > 5 ? Colors.red : Colors.green,
                  ),
                ),
              ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        "SUBMIT PRODUCTION LOG",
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

class MaterialInput {
  String? selectedMaterialId;
  final TextEditingController controller = TextEditingController();
}

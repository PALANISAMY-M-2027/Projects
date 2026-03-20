import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/inventory_provider.dart';
import '../../widgets/app_drawer.dart';

class PackingScreen extends StatefulWidget {
  const PackingScreen({super.key});

  @override
  State<PackingScreen> createState() => _PackingScreenState();
}

class _PackingScreenState extends State<PackingScreen> {
  String? _selectedSemiMaterial;
  String? _selectedFinishedMaterial;
  final _qtyCtrl = TextEditingController();
  final _packetsCtrl = TextEditingController();
  bool _isLoading = false;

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

  void _submitPacking() async {
    if (_selectedSemiMaterial == null ||
        _selectedFinishedMaterial == null ||
        _qtyCtrl.text.isEmpty ||
        _packetsCtrl.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please fill all fields")));
      return;
    }

    setState(() => _isLoading = true);
    final inventory = Provider.of<InventoryProvider>(context, listen: false);

    bool success = await inventory.processPacking(
      _selectedSemiMaterial!,
      _selectedFinishedMaterial!,
      double.parse(_qtyCtrl.text),
      int.parse(_packetsCtrl.text),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      _qtyCtrl.clear();
      _packetsCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Packing Completed Successfully!")),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to process packing.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventory = Provider.of<InventoryProvider>(context);
    final semiMaterials = inventory.materials
        .where((m) => m.type == 'SEMI')
        .toList();
    final finishedProducts = inventory.materials
        .where((m) => m.type == 'FINISHED')
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Packing Area"),
        backgroundColor: Colors.blueAccent,
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Split Semi-Finished Goods",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // Semi-Finished Selection
            DropdownButtonFormField<String>(
              value: _selectedSemiMaterial,
              hint: const Text("Select Semi-Finished Item"),
              items: semiMaterials.map((m) {
                return DropdownMenuItem(
                  value: m.id,
                  child: Text("${m.name} (${m.currentStock} Kg)"),
                );
              }).toList(),
              onChanged: (v) => setState(() => _selectedSemiMaterial = v),
              decoration: const InputDecoration(
                labelText: "From Semi-Finished",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),

            // Finished Product Selection
            DropdownButtonFormField<String>(
              value: _selectedFinishedMaterial,
              hint: const Text("Target Finished Product"),
              items: finishedProducts.map((m) {
                return DropdownMenuItem(value: m.id, child: Text(m.name));
              }).toList(),
              onChanged: (v) => setState(() => _selectedFinishedMaterial = v),
              decoration: const InputDecoration(
                labelText: "To Finished Goods",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),

            TextField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Total Weight to Pack (Kg)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),

            TextField(
              controller: _packetsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Number of Packets",
                border: OutlineInputBorder(),
                helperText: "Split the total weight into these many packets",
              ),
            ),
            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitPacking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        "PROCESS PACKING",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/inventory_provider.dart';

class MaterialHistoryScreen extends StatefulWidget {
  final String materialId;
  final String materialName;

  const MaterialHistoryScreen({
    super.key,
    required this.materialId,
    required this.materialName,
  });

  @override
  State<MaterialHistoryScreen> createState() => _MaterialHistoryScreenState();
}

class _MaterialHistoryScreenState extends State<MaterialHistoryScreen> {
  List<dynamic> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() async {
    final data = await Provider.of<InventoryProvider>(
      context,
      listen: false,
    ).fetchMaterialHistory(widget.materialId);
    if (!mounted) return;
    setState(() {
      _history = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("${widget.materialName} History"),
        backgroundColor: Colors.teal,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
          ? const Center(child: Text("No transaction history found."))
          : ListView.builder(
              itemCount: _history.length,
              itemBuilder: (context, index) {
                final h = _history[index];
                final isReceive = h['Type'] == 'IN' || h['Type'] == 'RECEIVE';
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: ListTile(
                    leading: Icon(
                      isReceive ? Icons.add_circle : Icons.remove_circle,
                      color: isReceive ? Colors.green : Colors.red,
                    ),
                    title: Text("${h['Type']} - ${h['Quantity']} Kg"),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("By: ${h['UserID']}"),
                        if (h['Supplier'] != null && h['Supplier'] != "")
                          Text("From: ${h['Supplier']}"),
                        if (h['Consumer'] != null && h['Consumer'] != "")
                          Text("To: ${h['Consumer']}"),
                        Text("Date: ${h['Created_At']}"),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

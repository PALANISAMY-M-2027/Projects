import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  final ApiService _api = ApiService();
  List<dynamic> _users = [];
  bool _isLoading = true;
  final List<String> _roles = ['ADMIN', 'KITCHEN', 'WAREHOUSE', 'PACKING'];

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  void _fetchUsers() async {
    final res = await _api.post({"action": "get_users"});
    if (res['status'] == 'success') {
      if (!mounted) return;
      setState(() {
        _users = res['data'];
        _isLoading = false;
      });
    }
  }

  void _editUser(dynamic user) {
    final nameCtrl = TextEditingController(text: user['Name']);
    final emailCtrl = TextEditingController(text: user['Email'] ?? '');
    String selectedRole = user['Role'];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Edit User"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: "Name"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(labelText: "Email"),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _roles.contains(selectedRole)
                  ? selectedRole
                  : _roles.first,
              items: _roles
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (val) => selectedRole = val!,
              decoration: const InputDecoration(labelText: "Role"),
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
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              await _api.post({
                "action": "update_user",
                "id": user['ID'],
                "name": nameCtrl.text,
                "email": emailCtrl.text,
                "role": selectedRole,
              });
              _fetchUsers();
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  void _deleteUser(String id) async {
    setState(() => _isLoading = true);
    await _api.post({"action": "delete_user", "id": id});
    _fetchUsers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Staff"),
        backgroundColor: Colors.purple,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _users.length,
              itemBuilder: (context, index) {
                final user = _users[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text(user['Name'][0])),
                    title: Text(user['Name']),
                    subtitle: Text(
                      "${user['Role']} • ${user['Email'] ?? 'No Email'}",
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _editUser(user),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteUser(user['ID'].toString()),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

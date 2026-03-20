import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/material_model.dart';
import '../models/order_model.dart';
import '../core/recipes.dart';

class InventoryProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  List<RawMaterial> _materials = [];
  List<Order> _orders = [];
  bool _isLoading = false;

  List<RawMaterial> get materials => _materials;
  List<Order> get orders => _orders;
  bool get isLoading => _isLoading;

  // Fetch from Google Sheets
  Future<void> fetchMaterials() async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await _api.post({"action": "get_raw_materials"});
      if (res['status'] == 'success') {
        final data = res['data'];
        List<dynamic> materialList = [];
        if (data is List) {
          materialList = data;
        } else if (data is Map && data['materials'] is List) {
          materialList = data['materials'];
        }
        _materials = materialList
            .map((json) => RawMaterial.fromJson(json))
            .toList();
      }
    } catch (e) {
      print("Error fetching materials: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Add New Material
  Future<bool> addMaterial(
    String name, {
    String type = 'RAW',
    String unit = 'KG',
  }) async {
    try {
      final res = await _api.post({
        "action": "add_new_material",
        "name": name,
        "type": type,
        "unit": unit,
      });
      if (res['status'] == 'success') {
        await fetchMaterials();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Log Production (Raw -> Semi)
  Future<bool> logProduction(
    String targetSemiId,
    double expected,
    double actual,
    double variance,
    String userId,
    List<Map<String, dynamic>> materials,
  ) async {
    try {
      final res = await _api.post({
        "action": "add_production_v2",
        "targetSemiId": targetSemiId,
        "userId": userId,
        "expected": expected,
        "actual": actual,
        "variance": variance,
        "materials": materials,
      });
      if (res['status'] == 'success') {
        await fetchMaterials();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Fetch History for a Material
  Future<List<dynamic>> fetchMaterialHistory(String materialId) async {
    try {
      final res = await _api.post({
        "action": "get_material_history",
        "materialId": materialId,
      });
      if (res['status'] == 'success') {
        return res['data'];
      }
    } catch (e) {
      print("Error fetching history: $e");
    }
    return [];
  }

  // Update Stock Logic with Supplier/Consumer Details
  Future<bool> updateStock(
    String id,
    String type,
    double qty,
    String userId, {
    String? supplier,
    String? consumer,
    String? orderId,
  }) async {
    try {
      final res = await _api.post({
        "action": "add_warehouse_entry_v2",
        "materialId": id,
        "type": type,
        "qty": qty,
        "userId": userId,
        "supplier": supplier ?? "",
        "consumer": consumer ?? "",
        "orderId": orderId ?? "",
      });
      if (res['status'] == 'success') {
        await fetchMaterials();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Place Order (For Customers)
  Future<bool> placeOrder(
    String productName,
    double qty,
    String customerId,
  ) async {
    try {
      final res = await _api.post({
        "action": "place_order",
        "productName": productName,
        "quantity": qty,
        "customerId": customerId,
      });
      if (res['status'] == 'success') {
        await fetchOrders();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Route Order (For Admin)
  Future<bool> routeOrder(String orderId, OrderStatus newStatus) async {
    try {
      final res = await _api.post({
        "action": "route_order",
        "orderId": orderId,
        "status": newStatus.name,
      });
      if (res['status'] == 'success') {
        await fetchOrders();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Fetch all orders
  Future<void> fetchOrders() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await _api.post({"action": "get_orders"});
      if (res['status'] == 'success') {
        _orders = (res['data'] as List)
            .map((json) => Order.fromJson(json))
            .toList();
      }
    } catch (e) {
      print("Error fetching orders: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Process Order Logic (Admin Auto-routing)
  Future<void> processOrder(Order order) async {
    final finishedProduct = _materials.firstWhere(
      (m) => m.name == order.productName && m.type == 'FINISHED',
      orElse: () => RawMaterial(
        id: '0',
        name: order.productName,
        currentStock: 0,
        lastUpdated: '',
        type: 'FINISHED',
        unit: 'KG',
      ),
    );

    OrderStatus targetStatus;
    if (order.quantity > finishedProduct.currentStock) {
      targetStatus = OrderStatus.KITCHEN;
    } else {
      targetStatus = OrderStatus.PACKING;
    }

    // Check if kitchen has enough raw materials if routed to kitchen
    if (targetStatus == OrderStatus.KITCHEN) {
      ProductRecipe? recipe;
      try {
        recipe = appRecipes.firstWhere(
          (r) => r.productName == order.productName,
        );
      } catch (e) {}

      if (recipe != null) {
        bool hasShortage = false;
        for (var ingredient in recipe.ingredients) {
          final material = _materials.firstWhere(
            (m) => m.name == ingredient.materialName,
            orElse: () => RawMaterial(
              id: '0',
              name: ingredient.materialName,
              currentStock: 0,
              lastUpdated: '',
              type: 'RAW',
              unit: 'KG',
            ),
          );
          if (material.currentStock < (order.quantity * ingredient.ratio)) {
            hasShortage = true;
            break;
          }
        }
        if (hasShortage) targetStatus = OrderStatus.SHORTAGE;
      }
    }

    await routeOrder(order.id, targetStatus);
  }

  // Packing logic
  Future<bool> processPacking(
    String semiId,
    String finishedId,
    double qty,
    int packetCount,
  ) async {
    try {
      final res = await _api.post({
        "action": "process_packing",
        "semiId": semiId,
        "finishedId": finishedId,
        "qty": qty,
        "packetCount": packetCount,
      });
      if (res['status'] == 'success') {
        await fetchMaterials();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}

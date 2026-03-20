enum OrderStatus { REQUESTED, KITCHEN, PACKING, SHORTAGE, COMPLETED }

class Order {
  final String id;
  final String productName;
  final double quantity;
  final String customerId;
  double issuedQuantity;
  OrderStatus status;
  final DateTime createdAt;
  DateTime updatedAt;

  Order({
    required this.id,
    required this.productName,
    required this.quantity,
    required this.customerId,
    this.issuedQuantity = 0.0,
    this.status = OrderStatus.REQUESTED,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['ID'].toString(),
      productName: json['Product'].toString(), // Based on Sheet column name
      quantity: double.tryParse(json['Quantity'].toString()) ?? 0.0,
      customerId: json['Customer_ID']?.toString() ?? 'SYSTEM',
      issuedQuantity:
          double.tryParse(json['Issued_Quantity'].toString()) ?? 0.0,
      status: _parseStatus(json['Status']),
      createdAt:
          DateTime.tryParse(json['Date']?.toString() ?? '') ?? DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['Updated_At']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  static OrderStatus _parseStatus(String? status) {
    switch (status) {
      case 'REQUESTED':
        return OrderStatus.REQUESTED;
      case 'KITCHEN':
        return OrderStatus.KITCHEN;
      case 'PACKING':
        return OrderStatus.PACKING;
      case 'SHORTAGE':
        return OrderStatus.SHORTAGE;
      case 'COMPLETED':
        return OrderStatus.COMPLETED;
      default:
        return OrderStatus.REQUESTED;
    }
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "productName": productName,
    "quantity": quantity,
    "customerId": customerId,
    "issuedQuantity": issuedQuantity,
    "status": status.name,
    "createdAt": createdAt.toIso8601String(),
    "updatedAt": updatedAt.toIso8601String(),
  };
}

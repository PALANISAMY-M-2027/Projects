class RawMaterial {
  final String id;
  final String name;
  final double currentStock;
  final String lastUpdated;
  final String type; // RAW, SEMI, FINISHED
  final String unit; // KG, LITRE

  RawMaterial({
    required this.id,
    required this.name,
    required this.currentStock,
    required this.lastUpdated,
    required this.type,
    required this.unit,
  });

  factory RawMaterial.fromJson(Map<String, dynamic> json) {
    return RawMaterial(
      id: json['ID'].toString(),
      name: json['Name'],
      currentStock: double.tryParse(json['Current_Stock_Kg'].toString()) ?? 0.0,
      lastUpdated: json['Last_Updated'] ?? '',
      type: json['Type'] ?? 'RAW',
      unit: json['Unit'] ?? 'KG',
    );
  }
}

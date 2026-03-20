class ProductionLog {
  final String batchId;
  final double expected;
  final double actual;
  final String variance;
  final String date;

  ProductionLog({
    required this.batchId,
    required this.expected,
    required this.actual,
    required this.variance,
    required this.date,
  });

  factory ProductionLog.fromJson(Map<String, dynamic> json) {
    return ProductionLog(
      batchId: json['Batch_ID'] ?? 'Unknown',
      expected: double.tryParse(json['Expected_Output'].toString()) ?? 0.0,
      actual: double.tryParse(json['Actual_Output'].toString()) ?? 0.0,
      variance: json['Variance_%'].toString(),
      date: json['Date'] ?? '',
    );
  }
}

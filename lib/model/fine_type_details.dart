class FineTypeDetails {
  final int id;
  final String title;
  final int defaultAmount;
  final DateTime createdAt;
  final DateTime updatedAt;

  FineTypeDetails({
    required this.id,
    required this.title,
    required this.defaultAmount,
    required this.createdAt,
    required this.updatedAt,
  });

  /// The same type at another price.
  FineTypeDetails withAmount(int amount) => amount == defaultAmount
      ? this
      : FineTypeDetails(
          id: id,
          title: title,
          defaultAmount: amount,
          createdAt: createdAt,
          updatedAt: updatedAt,
        );

  factory FineTypeDetails.fromJson(Map<String, dynamic> json) {
    return FineTypeDetails(
      id: json['id'],
      title: json['title'],
      defaultAmount: (json['default_amount'] as num).toInt(),
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }
}

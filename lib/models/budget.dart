class Budget {
  final int? id;
  final String category;
  final double monthlyLimit;

  const Budget({
    this.id,
    required this.category,
    required this.monthlyLimit,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category,
      'monthly_limit': monthlyLimit,
    };
  }

  factory Budget.fromMap(Map<String, dynamic> map) {
    return Budget(
      id: map['id'] as int?,
      category: map['category'] as String,
      monthlyLimit: (map['monthly_limit'] as num).toDouble(),
    );
  }

  Budget copyWith({
    int? id,
    String? category,
    double? monthlyLimit,
  }) {
    return Budget(
      id: id ?? this.id,
      category: category ?? this.category,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
    );
  }
}

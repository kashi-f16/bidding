class PaymentInfo {
  final String id;
  final String userId;
  final String method; // 'card', 'paypal', 'cash'
  final Map<String, dynamic> meta; // token, last4, expiry

  PaymentInfo({
    required this.id,
    required this.userId,
    required this.method,
    required this.meta,
  });

  factory PaymentInfo.fromMap(Map<String, dynamic> data, String id) {
    return PaymentInfo(
      id: id,
      userId: data['userId'] ?? '',
      method: data['method'] ?? 'card',
      meta: Map<String, dynamic>.from(data['meta'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'method': method,
    'meta': meta,
  };
}

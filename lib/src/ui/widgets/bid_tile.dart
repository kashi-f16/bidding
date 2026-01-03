import 'package:flutter/material.dart';

class BidTile extends StatelessWidget {
  final String username;
  final double amount;
  final String timeAgo;

  const BidTile({
    super.key,
    required this.username,
    required this.amount,
    required this.timeAgo,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.grey.shade200,
        child: const Icon(Icons.person, color: Colors.black54),
      ),
      title: Text(
        username,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(timeAgo),
      trailing: Text(
        '\$${amount.toStringAsFixed(2)}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}

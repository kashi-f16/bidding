import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../viewmodels/bid_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

/// Quick bid dialog that can be shown from anywhere in the app
class QuickBidDialog extends ConsumerStatefulWidget {
  final String auctionId;
  final String auctionTitle;
  final double minBid;

  const QuickBidDialog({
    super.key,
    required this.auctionId,
    required this.auctionTitle,
    required this.minBid,
  });

  @override
  ConsumerState<QuickBidDialog> createState() => _QuickBidDialogState();
}

class _QuickBidDialogState extends ConsumerState<QuickBidDialog> {
  final controller = TextEditingController();
  String errorMessage = '';
  bool loading = false;

  @override
  void initState() {
    super.initState();
    // Set default bid to minimum + $5
    controller.text = (widget.minBid + 5).toStringAsFixed(2);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.gavel, color: AppTheme.primary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Place Your Bid',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        widget.auctionTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Minimum bid info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: Colors.blue.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Minimum bid: \$${widget.minBid.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.blue.shade900,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Bid amount input
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Your Bid Amount',
                prefixText: '\$ ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppTheme.primary, width: 2),
                ),
                errorText: errorMessage.isNotEmpty ? errorMessage : null,
              ),
            ),
            const SizedBox(height: 12),

            // Quick bid buttons
            Text(
              'Quick Amounts:',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      controller.text = (widget.minBid + 5).toStringAsFixed(2);
                      setState(() => errorMessage = '');
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text('+\$5'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      controller.text = (widget.minBid + 10).toStringAsFixed(2);
                      setState(() => errorMessage = '');
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text('+\$10'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      controller.text = (widget.minBid + 25).toStringAsFixed(2);
                      setState(() => errorMessage = '');
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text('+\$25'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Submit button
            AppButton(
              label: loading ? 'Placing Bid...' : 'Confirm Bid',
              onPressed: loading ? null : _submitBid,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitBid() async {
    final amount = double.tryParse(controller.text) ?? 0.0;

    // Validation
    if (amount <= 0) {
      setState(() => errorMessage = 'Please enter a valid amount');
      return;
    }
    if (amount <= widget.minBid) {
      setState(
        () => errorMessage =
            'Bid must be higher than \$${widget.minBid.toStringAsFixed(2)}',
      );
      return;
    }

    setState(() {
      loading = true;
      errorMessage = '';
    });

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final user = ref.read(authServiceProvider).currentUser;
      final userId = user?.uid ?? 'Demo User';

      await ref
          .read(bidViewModelProvider)
          .placeBid(widget.auctionId, widget.auctionTitle, {
            'auctionId': widget.auctionId,
            'userId': userId,
            'amount': amount,
            'createdAt': DateTime.now(),
          });

      if (navigator.mounted) navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Bid of \$${amount.toStringAsFixed(2)} placed successfully!',
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      setState(() {
        loading = false;
        errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }
}

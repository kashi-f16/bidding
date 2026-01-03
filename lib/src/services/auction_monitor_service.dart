import 'dart:async';
import 'dart:developer' as dev;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/notification_service.dart';
import '../services/bid_service.dart';
import '../models/auction_model.dart';

final auctionMonitorServiceProvider = Provider<AuctionMonitorService>((ref) {
  return AuctionMonitorService(ref.watch(notificationServiceProvider));
});

/// Service to monitor and handle auction endings
class AuctionMonitorService {
  final NotificationService _notificationService;
  final BidService _bidService = BidService();
  Timer? _timer;
  final Set<String> _processedAuctions = {};
  final Set<String> _notifiedEndingSoon = {};

  AuctionMonitorService(this._notificationService);

  /// Start monitoring auctions
  void startMonitoring() {
    // Check every 60 seconds for expired auctions and ending soon (optimized for performance)
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      _checkExpiredAuctions();
      _checkEndingSoonAuctions();
    });
    // Delay first check by 10 seconds to allow app to fully load
    Future.delayed(const Duration(seconds: 10), () {
      _checkExpiredAuctions();
      _checkEndingSoonAuctions();
    });
  }

  /// Stop monitoring
  void stopMonitoring() {
    _timer?.cancel();
    _timer = null;
  }

  /// Check for expired auctions and process them
  Future<void> _checkExpiredAuctions() async {
    try {
      final now = DateTime.now();
      final snapshot = await FirebaseFirestore.instance
          .collection('auctions')
          .where('endTime', isLessThanOrEqualTo: now)
          .where('status', isEqualTo: 'active')
          .get();

      for (final doc in snapshot.docs) {
        if (_processedAuctions.contains(doc.id)) continue;

        final auction = AuctionModel.fromJson({...doc.data(), 'id': doc.id});

        // Mark as closed
        await doc.reference.update({'status': 'closed', 'closedAt': now});

        // Notify winner if there was a bid
        if (auction.highestBidUser != null &&
            auction.highestBidUser!.isNotEmpty) {
          await _notificationService.notifyAuctionWon(
            userId: auction.highestBidUser!,
            auctionId: auction.id,
            auctionTitle: auction.title,
            winningBid: auction.highestBid,
          );

          // Get all other bidders and notify them they lost
          final bids = await _bidService.getAuctionBids(auction.id).first;
          final loserIds = bids
              .map((bid) => bid.userId)
              .where((userId) => userId != auction.highestBidUser)
              .toSet();

          for (final userId in loserIds) {
            await _notificationService.notifyAuctionLost(
              userId: userId,
              auctionId: auction.id,
              auctionTitle: auction.title,
              winningBid: auction.highestBid,
            );
          }
        }

        // Mark as processed
        _processedAuctions.add(doc.id);
        dev.log('Closed expired auction: ${auction.title}');
      }
    } catch (e) {
      dev.log('Error checking expired auctions', error: e);
    }
  }

  /// Check for auctions ending soon (within 1 hour) and notify bidders
  Future<void> _checkEndingSoonAuctions() async {
    try {
      final now = DateTime.now();
      final oneHourFromNow = now.add(const Duration(hours: 1));

      final snapshot = await FirebaseFirestore.instance
          .collection('auctions')
          .where('endTime', isGreaterThan: now)
          .where('endTime', isLessThanOrEqualTo: oneHourFromNow)
          .where('status', isEqualTo: 'active')
          .get();

      for (final doc in snapshot.docs) {
        if (_notifiedEndingSoon.contains(doc.id)) continue;

        final auction = AuctionModel.fromJson({...doc.data(), 'id': doc.id});

        // Get all bidders for this auction
        final bids = await _bidService.getAuctionBids(auction.id).first;
        final bidderIds = bids.map((bid) => bid.userId).toSet();

        // Notify all bidders
        for (final userId in bidderIds) {
          await _notificationService.notifyAuctionEnding(
            userId: userId,
            auctionId: auction.id,
            auctionTitle: auction.title,
          );
        }

        // Mark as notified
        _notifiedEndingSoon.add(doc.id);
        dev.log('Notified ending soon for auction: ${auction.title}');
      }
    } catch (e) {
      dev.log('Error checking ending soon auctions', error: e);
    }
  }

  /// Manually check now (for testing or manual triggers)
  Future<void> checkNow() async {
    await _checkExpiredAuctions();
    await _checkEndingSoonAuctions();
  }

  /// Clear caches (useful for testing)
  void clearCache() {
    _processedAuctions.clear();
    _notifiedEndingSoon.clear();
  }
}

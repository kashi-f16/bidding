# EKS Bidding (Flutter)

This repository is a starter Flutter mobile app named "EKS Bidding" — an auction/bidding application with Firebase backend (Auth, Firestore, Storage) and a modern, red-themed UI.

What I added so far:

- Project skeleton with MVVM-like architecture (models, services, viewmodels, ui/widgets, ui/screens)
- Firebase initialization hooks and stub options (see notes below)
- Authentication service (email/password + Google Sign-In)
- Firestore service with transactional bid placement (prevents bids below current highest)
- Storage & mock payment service
- Realtime streams for auctions and bids
- UI screens (Splash, Onboarding, Login, Register, Home, Search, Auction Detail, Create Auction, Payment, Profile, Notifications)
- Reusable widgets (Product cards, Category chips, Timer, Bid tiles, Credit card, Red button, Bottom nav)
- Firestore security rules in `firestore.rules` (basic validation: only authenticated users can place bids higher than current highest and before auction end)

Next steps you can run locally:

1. Install dependencies

```powershell
flutter pub get
```

2. Configure Firebase

- Install FlutterFire CLI and run `flutterfire configure` to generate `lib/firebase_options.dart` for your project platforms. This will configure Firebase Auth, Firestore and Storage.

3. Run the app

```powershell
flutter run -d <device id>
```

Notes / suggestions to go production:

- Replace the stubbed `firebase_options_stub.dart` by running `flutterfire configure` and making sure `lib/firebase_options.dart` is generated and checked-in to your environment (or use CI secrets).
- Deploy server-side Cloud Functions or a scheduled job to auto-close auctions and send notifications when auctions end / users are outbid (security rules limit direct client actions but server enforcement is recommended).
- Add secure payment integration (Stripe/PayPal) on a backend instead of the mock PaymentService.
- Improve Firestore rules / indices and add tests for edge cases.


A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

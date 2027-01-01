# GariGo backend setup

The Flutter app currently has device-local demo persistence. These files are the secure starting point for a Firebase/Cloud Firestore backend; they do not mean a Firebase project is connected or deployed.

## Collections
- `users/{uid}`: account profile and verification state
- `trips/{tripId}`: driver trip and empty-return listings
- `bookings/{bookingId}`: passenger requests and booking status
- `complaints/{complaintId}`: user reports for admin review
- `driver_verifications/{uid}`: driver licence/vehicle verification application; approval is admin-only
- `payment_intents/{paymentId}`: payment attempt metadata; only a trusted server/admin can confirm payment

## Before enabling production
1. Create a Firebase project owned by the app operator.
2. Register the Android app using its actual applicationId.
3. Enable Phone Authentication and Cloud Firestore.
4. Add the generated Android Firebase configuration to the app (never commit service-account private keys).
5. Deploy `firestore.rules` and test every role with the Firebase Emulator.
6. Configure admin custom claims using a trusted server; never let a client set its own admin claim.
7. Add server-side validation, rate limits, audit logs, privacy policy, deletion flow and backup before launch.

Phone OTP/SMS availability, quotas and billing depend on the Firebase project and country configuration. Payment processing must be integrated through a server-verified provider; never trust payment status supplied by the app.

## Current app-side preparation

- The app can request foreground device location permission and show the current coordinates. This is not continuous/background tracking and does not share location with another user.
- The driver verification form currently stores a pending application on the device only. It does not upload licence details or verify government records.
- Firestore rules now reserve owner/admin access for driver verification records and prevent clients from marking payment intents as paid.
- The app still uses local-only demo trips/bookings. Firebase Auth, Firestore client integration, server functions, admin authentication and payment provider integration are not configured.

## Admin and payments

Build the admin panel only after trusted Firebase Authentication custom claims are configured. Admin status must be assigned by a trusted server, never by a client-side toggle. Payment provider credentials and callback/webhook verification must live on a trusted backend; the mobile app must never declare a payment successful by itself.

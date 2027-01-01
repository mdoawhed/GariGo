# GariGo backend setup

The Flutter app currently has device-local demo persistence. These files are the secure starting point for a Firebase/Cloud Firestore backend; they do not mean a Firebase project is connected or deployed.

## Collections
- `users/{uid}`: account profile and verification state
- `trips/{tripId}`: driver trip and empty-return listings
- `bookings/{bookingId}`: passenger requests and booking status
- `complaints/{complaintId}`: user reports for admin review

## Before enabling production
1. Create a Firebase project owned by the app operator.
2. Register the Android app using its actual applicationId.
3. Enable Phone Authentication and Cloud Firestore.
4. Add the generated Android Firebase configuration to the app (never commit service-account private keys).
5. Deploy `firestore.rules` and test every role with the Firebase Emulator.
6. Configure admin custom claims using a trusted server; never let a client set its own admin claim.
7. Add server-side validation, rate limits, audit logs, privacy policy, deletion flow and backup before launch.

Phone OTP/SMS availability, quotas and billing depend on the Firebase project and country configuration. Payment processing must be integrated through a server-verified provider; never trust payment status supplied by the app.

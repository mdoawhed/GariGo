# GariGo implementation status

Last updated: 2 January 2027

## Product scope
- One Android app with passenger and driver modes.
- Green/white GariGo interface.
- Bangladesh phone OTP sign-in.
- Search and publish vehicle trips, including empty-return trips.
- Passenger booking requests; driver accept/reject/complete; passenger cancellation and status view.
- Driver verification application, driver ratings and complaint handling.
- Owner-only admin moderation.
- bKash is deliberately deferred and is not part of the current build scope.

## Implemented in source
- Flutter app and Firebase phone-auth gate.
- Firestore repository methods for trip publishing/discovery, booking lifecycle, driver verification, ratings and complaints.
- Main UI connected to Firestore for trip listing, trip publishing, booking requests and booking status.
- Drivers can view and cancel their own active trip posts; available seats are displayed and full trips are hidden from passenger search.
- Booking acceptance uses a Firestore transaction to decrement seat capacity atomically; rules require the seat decrement in the same transaction.
- Driver verification form submits to Firestore.
- Completed passengers can submit a driver rating across behavior, safety and traffic-rule compliance.
- Admin interface is gated by Firebase custom claim `admin: true`; it can approve/reject driver verification applications and moderate complaints.
- Firestore security rules restrict privileged operations to trusted admin claims and validate booking/rating ownership.
- Composite indexes configured for trip, booking, verification and complaint streams.
- Trusted one-time owner claim script: `scripts/set_owner_admin.mjs`. It requires a service-account file kept outside this repository and the owner's Firebase Auth UID.
- GitHub Actions currently runs Firestore rules tests and Flutter widget tests only. APK build/upload is intentionally disabled until the final release, as requested by the owner.

## Important limitations / not yet verified
- A successful GitHub build does not prove the live Firebase project is configured or the app works across two real phones.
- Firestore rules and indexes are repository source and still need deployment to the owner's Firebase project.
- Real SMS OTP, live Firestore read/write, and two-device booking flow must be tested against the actual Firebase project.
- The owner admin claim must be provisioned after the owner's Firebase Auth UID is known. Never put service-account credentials in GitHub or chat.
- Push notifications, trip seat-capacity transactions, server-side abuse/rate controls, driver contact privacy, and full account deletion/privacy lifecycle remain to be completed.
- Driver verification is an admin review workflow; it is not an automatic government license validation.
- Trip form now supports seat count and an explicit empty-return choice; optional fare entry and trip messaging remain future refinements.
- bKash integration is intentionally postponed.

## Trusted owner admin provisioning
1. The owner signs in to GariGo with their own phone OTP and obtains their Firebase Authentication UID from the Firebase Console.
2. A trusted operator environment with Firebase Admin SDK installed sets `GOOGLE_APPLICATION_CREDENTIALS` to a private service-account JSON file outside the repository and `GARIGO_OWNER_UID` to that UID.
3. Run `node scripts/set_owner_admin.mjs`.
4. The owner signs out and signs in again so the new custom claim is refreshed.
5. Never commit the service-account JSON file, private keys, OTPs or passwords.

## Release policy
Do not build or distribute intermediate APKs. Re-enable the release APK job only after the remaining implementation, security checks, live Firebase setup and multi-device acceptance tests are complete.

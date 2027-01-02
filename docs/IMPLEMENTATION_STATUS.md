# GariGo implementation status

Last checked: 2 January 2027

## Current Android build
- Flutter Android project and release APK workflow are present.
- The previous GitHub Actions build (#32) completed successfully and produced a release APK artifact.
- Existing screens are a local demonstration: search, sample return-trip listings, local trip posting, local booking requests, driver sample profiles, local driver-verification application, profile fields and device location lookup.
- Local data uses SharedPreferences. It is not shared with other phones.

## Security preparation completed in repository
- Firestore rules were tightened to prevent users from adding or changing privileged profile fields.
- Trip owners cannot transfer a trip to another account by changing driverId.
- Client updates to bookings are limited to allowed status changes.
- Driver verification and payment records remain restricted; clients cannot mark a payment as paid.
- These rules are source files only. They have NOT been deployed or tested against a live Firebase project or emulator.

## Phone OTP implementation started (2 January 2027)\n- Added Firebase Core and Firebase Auth Flutter dependencies.\n- Added a phone-number sign-in screen with Bangladesh number validation, SMS code sending, six-digit code verification, automatic verification callback and Firebase auth session gate.\n- The app intentionally blocks demo entry when Firebase is not configured; no fake OTP is accepted.\n- Real SMS delivery is NOT active yet because the owner Firebase project/app configuration, Phone provider enablement and Android app verification settings are not present in the repository.\n\n## Still required before real-world use
1. Create/authorize the owner's Firebase project and register the Android application with the exact application ID.
2. Configure Firebase Phone Authentication, Firestore, Android app verification and billing/quotas.
3. Add generated Firebase client configuration and FlutterFire setup.
4. Implement authenticated phone OTP sign-in, session restore, sign-out and account deletion.
5. Replace local-only trip, booking, profile and verification persistence with Firestore repositories.
6. Implement server-side validation and trusted admin custom claims; identify the owner's UID after sign-in.
7. Build the owner admin interface for driver verification, reports and account moderation.
8. Add driver rating and complaint workflows with abuse prevention.
9. Integrate bKash only after merchant onboarding; create and verify payments on a trusted backend.
10. Add push notifications, privacy/retention controls, emulator security tests and multi-device testing.
11. Build and test a new release APK after the above integrations.

## Owner actions that cannot safely be fabricated
- Authorize access to an owner-controlled Firebase project or create one.
- Complete bKash merchant onboarding directly with bKash.
- Provide/confirm the Firebase account UID for the initial owner-admin claim after OTP sign-in is working.

Never put OTPs, passwords, Firebase service-account private keys or bKash secrets in source control or chat.


## Scope update (2 January 2027)
- Owner decision: exclude bKash/payment from the app for now. No payment flow is in the active implementation scope.
- Added the Cloud Firestore dependency and a repository/data layer for authenticated trip publishing, trip discovery, bookings, driver verification submissions, driver ratings and complaints.
- Firestore rules now include public driver display profiles, empty-return trip metadata and completed-booking-linked driver ratings. Payment-intent rules and payment emulator test were removed.
- Important: the visible Flutter screens are not yet migrated to this repository layer. They still use local sample data/SharedPreferences. The repository layer is a foundation, not a completed multi-user app.
- Firestore rules are still not deployed to the live Firebase project. The app still needs owner-side Firebase setup verification, initial admin provisioning, UI integration, multi-device tests and production hardening.

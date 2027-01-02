# GariGo Firebase backend setup

GariGo source now includes Firebase Phone Authentication, Firestore repositories, Firestore security rules, composite indexes, online trip/booking screens, driver verification, rating and admin moderation UI.

## Firebase project requirements
1. Register the Android app with application ID `com.garigo.garigo` and keep the correct Firebase Android client config at `config/google-services.json`.
2. Enable Phone Authentication in Firebase Authentication.
3. Create the Cloud Firestore database in the required region.
4. Deploy rules and indexes from the repository:
   `firebase deploy --only firestore:rules,firestore:indexes`
5. Configure Android app verification for Phone Authentication, including SHA fingerprints required by the Firebase project.
6. Test SMS OTP on a real Bangladesh mobile number and confirm authentication works on two separate devices.

## Owner admin access
Admin access is controlled only by the Firebase custom claim `admin: true`. No in-app control can grant admin privileges.
After the owner signs in and their Firebase Auth UID is known, run the trusted script `scripts/set_owner_admin.mjs` from a secure operator environment:
- Set `GOOGLE_APPLICATION_CREDENTIALS` to a service-account JSON file stored outside the repository.
- Set `GARIGO_OWNER_UID` to the owner's Firebase Auth UID.
- Run `node scripts/set_owner_admin.mjs`.
- Owner signs out and signs in again to refresh claims.
Never upload or commit service-account credentials.

## Collections
- `users/{uid}`: private account profile.
- `driver_public_profiles/{uid}`: public driver display profile.
- `trips/{tripId}`: active trip and empty-return listing.
- `bookings/{bookingId}`: passenger request and driver decision.
- `driver_verifications/{uid}`: private driver license and vehicle registration submission.
- `driver_ratings/{bookingId}`: one rating per completed booking.
- `complaints/{complaintId}`: user complaint for admin moderation.

## Current scope and limitations
- bKash/payment is intentionally excluded until a later phase.
- Real SMS and live Firestore have to be validated against the owner's actual Firebase project; source configuration alone is not proof of live operation.
- Driver verification is a manual admin review, not an automatic government database check.
- Continuous location sharing, push notifications, booking seat-capacity transactions, abuse throttling, and full privacy/account-deletion lifecycle still need work.
- The GitHub workflow currently runs automated rules and Flutter tests. APK creation is deliberately held until final acceptance testing.


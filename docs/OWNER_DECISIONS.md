# GariGo — product decisions and integration checklist

Owner-approved product choices (1 January 2027):
- Payment method: bKash.
- Primary administrator: the app owner (single owner-admin).
- Sign-in: Bangladesh mobile number with SMS OTP.

## Implementation boundaries
These choices are product requirements, not proof that external services are connected. The current Flutter app is still a local demo. Do not display payment success, verified-driver status, or authenticated account status until a trusted backend confirms it.

## SMS OTP (Firebase Authentication)
1. The owner creates/uses a Firebase project and registers the Android app with the exact application ID.
2. Enable Phone provider in Firebase Authentication and configure allowed regions, quotas, billing and app verification.
3. Add the generated Firebase Android configuration and FlutterFire options to the project.
4. Implement phone sign-in, OTP resend throttling, session restore, sign-out and account deletion.
5. Test on real Android devices with Firebase test phone numbers before live SMS.

Never ask the owner to paste passwords, OTPs, service-account private keys, or payment secrets into chat or commit them to Git.

## Firestore and admin
- Store users, trips, bookings, driver verification applications and payment intents in Firestore.
- The owner is the only initial admin. Grant the admin custom claim from a trusted server/Cloud Function after verifying the owner's UID; never provide a client-side admin switch.
- Deploy and emulator-test firestore.rules before using production data.
- Admin review must show pending driver applications and allow approve/reject actions only for admin claims.

## bKash payments
- Use a bKash merchant account and obtain the official checkout/API onboarding credentials directly from bKash.
- Keep credentials and payment callback/webhook verification on a trusted server/Cloud Function, not in the Flutter app.
- App creates a payment intent; backend creates/validates the checkout and verifies the final transaction. Only backend confirmation can mark it paid.
- Until merchant onboarding and backend verification are complete, show bKash as planned/not yet available. Never collect a PIN or OTP in GariGo.

## Work still requiring owner action
- Provide a Firebase project / authorize configuration access.
- Complete bKash merchant onboarding and server-side credentials directly with the payment provider.
- Confirm the owner's Firebase account UID for the initial admin claim after SMS sign-in is configured.

import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

const uid = process.env.GARIGO_OWNER_UID?.trim();
if (!uid) {
  throw new Error('Set GARIGO_OWNER_UID to the owner Firebase Authentication UID.');
}
if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  throw new Error('Set GOOGLE_APPLICATION_CREDENTIALS to a private service-account JSON file outside this repository.');
}

initializeApp({ credential: applicationDefault() });
const auth = getAuth();
const user = await auth.getUser(uid);
await auth.setCustomUserClaims(uid, { ...(user.customClaims ?? {}), admin: true });
console.log(`Owner admin claim assigned to Firebase UID ${uid}. Ask the owner to sign out and sign in again.`);

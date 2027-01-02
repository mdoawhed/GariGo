import fs from "node:fs";
import { after, before, beforeEach, test } from "node:test";
import assert from "node:assert/strict";
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails
} from "@firebase/rules-unit-testing";
import { doc, setDoc, updateDoc, deleteDoc } from "firebase/firestore";

const projectId = "demo-garigo";
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: { rules: fs.readFileSync("firestore.rules", "utf8") }
  });
});

beforeEach(async () => env.clearFirestore());
after(async () => env.cleanup());

test("users cannot assign themselves admin or privileged fields", async () => {
  const db = env.authenticatedContext("passenger-1").firestore();
  await assertFails(setDoc(doc(db, "users/passenger-1"), {
    uid: "passenger-1", name: "Test User", phone: "01700000000",
    role: "admin"
  }));
});

test("users can create a basic own profile", async () => {
  const db = env.authenticatedContext("passenger-2").firestore();
  await assertSucceeds(setDoc(doc(db, "users/passenger-2"), {
    uid: "passenger-2", name: "Test User", phone: "01700000000"
  }));
});

test("a driver cannot transfer ownership of a trip", async () => {
  const db = env.authenticatedContext("driver-1").firestore();
  const trip = doc(db, "trips/trip-1");
  await assertSucceeds(setDoc(trip, {
    driverId: "driver-1", from: "Mymensingh", to: "Dhaka",
    date: "2027-01-03", vehicleType: "Car", availableSeats: 3,
    price: 1000, status: "active"
  }));
  await assertFails(updateDoc(trip, { driverId: "driver-2" }));
});

test("a passenger cannot change a booking to accepted", async () => {
  await env.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "bookings/booking-1"), {
      passengerId: "passenger-1", driverId: "driver-1",
      status: "pending", tripId: "trip-1"
    });
  });
  const db = env.authenticatedContext("passenger-1").firestore();
  await assertFails(updateDoc(doc(db, "bookings/booking-1"), {
    status: "accepted"
  }));
});

test("a client cannot mark its payment as paid", async () => {
  const db = env.authenticatedContext("passenger-3").firestore();
  const payment = doc(db, "payment_intents/payment-1");
  await assertSucceeds(setDoc(payment, {
    userId: "passenger-3", bookingId: "booking-1",
    amount: 1000, currency: "BDT", provider: "bkash",
    status: "initiated"
  }));
  await assertFails(updateDoc(payment, { status: "paid" }));
});

test("a driver cannot read another driver's verification record", async () => {
  await env.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "driver_verifications/driver-2"), {
      uid: "driver-2", status: "pending"
    });
  });
  const db = env.authenticatedContext("driver-1").firestore();
  await assertFails(deleteDoc(doc(db, "driver_verifications/driver-2")));
});

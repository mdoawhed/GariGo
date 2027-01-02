import fs from "node:fs";
import { after, before, beforeEach, test } from "node:test";
import assert from "node:assert/strict";
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails
} from "@firebase/rules-unit-testing";
import { doc, getDoc, setDoc, updateDoc } from "firebase/firestore";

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

test("a driver cannot read another driver's verification record", async () => {
  await env.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "driver_verifications/driver-2"), {
      uid: "driver-2", status: "pending"
    });
  });
  const db = env.authenticatedContext("driver-1").firestore();
  await assertFails(getDoc(doc(db, "driver_verifications/driver-2")));
});

test("a passenger can only book an active trip owned by the stated driver", async () => {
  await env.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "trips/active-trip"), {
      driverId: "driver-1", from: "Mymensingh", to: "Dhaka",
      date: "2027-01-03", vehicleType: "Car",
      availableSeats: 3, emptyReturn: true, status: "active"
    });
    await setDoc(doc(db, "trips/closed-trip"), {
      driverId: "driver-1", from: "Dhaka", to: "Mymensingh",
      date: "2027-01-03", vehicleType: "Car",
      availableSeats: 3, emptyReturn: true, status: "cancelled"
    });
  });

  const db = env.authenticatedContext("passenger-3").firestore();
  const validBooking = {
    tripId: "active-trip", passengerId: "passenger-3",
    driverId: "driver-1", from: "Mymensingh", to: "Dhaka",
    date: "2027-01-03", vehicleType: "Car", status: "pending"
  };
  await assertSucceeds(setDoc(doc(db, "bookings/valid-booking"), validBooking));
  await assertFails(setDoc(doc(db, "bookings/wrong-driver"), {
    ...validBooking, driverId: "driver-2"
  }));
  await assertFails(setDoc(doc(db, "bookings/closed-trip"), {
    ...validBooking, tripId: "closed-trip"
  }));
});

test("a driver cannot create a booking request for their own trip", async () => {
  await env.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "trips/driver-own-trip"), {
      driverId: "driver-4", status: "active"
    });
  });
  const db = env.authenticatedContext("driver-4").firestore();
  await assertFails(setDoc(doc(db, "bookings/self-booking"), {
    tripId: "driver-own-trip", passengerId: "driver-4",
    driverId: "driver-4", from: "A", to: "B",
    date: "2027-01-03", vehicleType: "Car", status: "pending"
  }));
});

import fs from "node:fs";
import { after, before, beforeEach, test } from "node:test";
import assert from "node:assert/strict";
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails
} from "@firebase/rules-unit-testing";
import { doc, getDoc, runTransaction, setDoc, updateDoc } from "firebase/firestore";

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


test("only an admin can approve a driver verification", async () => {
  await env.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "driver_verifications/driver-9"), {
      uid: "driver-9", status: "pending"
    });
  });
  const regular = env.authenticatedContext("regular-user").firestore();
  await assertFails(updateDoc(doc(regular, "driver_verifications/driver-9"), {
    status: "approved", reviewedBy: "regular-user"
  }));
  const admin = env.authenticatedContext("owner-admin", { admin: true }).firestore();
  await assertSucceeds(updateDoc(doc(admin, "driver_verifications/driver-9"), {
    status: "approved", reviewedBy: "owner-admin"
  }));
});

test("only an admin can moderate complaints", async () => {
  await env.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "complaints/complaint-1"), {
      userId: "passenger-10", category: "safety", description: "Test",
      status: "open"
    });
  });
  const regular = env.authenticatedContext("passenger-10").firestore();
  await assertFails(updateDoc(doc(regular, "complaints/complaint-1"), {
    status: "resolved", reviewedBy: "passenger-10"
  }));
  const admin = env.authenticatedContext("owner-admin", { admin: true }).firestore();
  await assertSucceeds(updateDoc(doc(admin, "complaints/complaint-1"), {
    status: "resolved", reviewedBy: "owner-admin"
  }));
});

test("driver ratings can only be created by passenger after completed booking", async () => {
  await env.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "bookings/completed-booking"), {
      passengerId: "passenger-11", driverId: "driver-11", status: "completed"
    });
    await setDoc(doc(context.firestore(), "bookings/pending-booking"), {
      passengerId: "passenger-11", driverId: "driver-11", status: "pending"
    });
  });
  const db = env.authenticatedContext("passenger-11").firestore();
  const rating = {
    bookingId: "completed-booking", driverId: "driver-11",
    reviewerId: "passenger-11", behavior: 5, safety: 4,
    trafficRules: 5, comment: "ভালো", createdAt: new Date()
  };
  await assertSucceeds(setDoc(doc(db, "driver_ratings/completed-booking"), rating));
  await assertFails(setDoc(doc(db, "driver_ratings/pending-booking"), {
    ...rating, bookingId: "pending-booking"
  }));
});


test("driver acceptance must atomically reduce the trip seat count", async () => {
  await env.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "trips/seat-trip"), {
      driverId: "driver-seat", status: "active", availableSeats: 2
    });
    await setDoc(doc(db, "bookings/seat-booking"), {
      tripId: "seat-trip", passengerId: "passenger-seat",
      driverId: "driver-seat", status: "pending"
    });
  });
  const db = env.authenticatedContext("driver-seat").firestore();
  await assertFails(updateDoc(doc(db, "bookings/seat-booking"), {
    status: "accepted"
  }));
  await assertSucceeds(runTransaction(db, async transaction => {
    const tripRef = doc(db, "trips/seat-trip");
    const bookingRef = doc(db, "bookings/seat-booking");
    const trip = await transaction.get(tripRef);
    const booking = await transaction.get(bookingRef);
    transaction.update(tripRef, { availableSeats: trip.data().availableSeats - 1 });
    transaction.update(bookingRef, { status: "accepted" });
  }));
});


test("trip seat count cannot be increased beyond the supported limit", async () => {
  const db = env.authenticatedContext("driver-capacity").firestore();
  const trip = doc(db, "trips/capacity-trip");
  await assertSucceeds(setDoc(trip, {
    driverId: "driver-capacity", from: "A", to: "B",
    date: "2027-01-03", vehicleType: "Car",
    availableSeats: 4, emptyReturn: false, status: "active"
  }));
  await assertFails(updateDoc(trip, { availableSeats: 21 }));
  await assertSucceeds(updateDoc(trip, { availableSeats: 0 }));
});

test("complaints need a valid category and a useful description", async () => {
  const db = env.authenticatedContext("complainant-1").firestore();
  await assertFails(setDoc(doc(db, "complaints/too-short"), {
    userId: "complainant-1", category: "নিরাপত্তা",
    description: "bad", status: "open"
  }));
  await assertFails(setDoc(doc(db, "complaints/bad-category"), {
    userId: "complainant-1", category: "unknown",
    description: "This is a longer complaint", status: "open"
  }));
  await assertSucceeds(setDoc(doc(db, "complaints/valid"), {
    userId: "complainant-1", category: "নিরাপত্তা",
    description: "এই গাড়ির চালক খুব দ্রুত চালাচ্ছিলেন", status: "open"
  }));
});

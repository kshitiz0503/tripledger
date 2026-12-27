/**
 * Loads the reference "Manali Trip 2026" from the wireframe, through the same
 * services the API uses, so the seeded data obeys every rule a real request
 * would. Running it twice leaves one trip: the users are matched on their
 * email, the trip on its owner and name, and each expense on the fixed
 * `clientId` below, which is the same retry protection endpoint 30 relies on.
 */
import { connectDatabase, disconnectDatabase } from '../src/config/database.js';
import * as attachmentService from '../src/modules/attachments/attachment.service.js';
import { presentBalances } from '../src/modules/balances/balance.presenter.js';
import * as balanceService from '../src/modules/balances/balance.service.js';
import { Expense } from '../src/modules/expenses/expense.model.js';
import * as expenseService from '../src/modules/expenses/expense.service.js';
import * as memberService from '../src/modules/members/member.service.js';
import { planSettlements } from '../src/modules/settlements/plan.js';
import { presentPlan } from '../src/modules/settlements/settlement.presenter.js';
import { Trip } from '../src/modules/trips/trip.model.js';
import * as tripService from '../src/modules/trips/trip.service.js';
import { User } from '../src/modules/users/user.model.js';
import * as userService from '../src/modules/users/user.service.js';
import { formatPaise } from '../src/shared/money.js';

const PASSWORD = process.env.SEED_PASSWORD ?? 'manali-trip-2026-seed';

const PEOPLE = [
  { key: 'K', name: 'Kshitiz', email: 'kshitiz@example.com', role: 'admin' },
  { key: 'S', name: 'Sagar', email: 'sagar@example.com', role: 'member' },
  { key: 'R', name: 'Rahul', email: 'rahul@example.com', role: 'member' },
  { key: 'A', name: 'Aman', email: 'aman@example.com', role: 'member' },
  { key: 'M', name: 'Mohit', email: 'mohit@example.com', role: 'member' },
];

const TRIP = {
  name: 'Manali Trip 2026',
  destination: 'Manali, Himachal Pradesh',
  startDate: '2026-12-26',
  endDate: '2026-12-29',
  currency: 'INR',
  requirePayerConfirmation: false,
};

/**
 * Local times are IST (UTC+5:30), so 8:42 PM in Old Manali is 15:12Z — the same
 * instant API.md §3.5 uses in its worked example.
 *
 * `addedBy` follows the status rule in BACKEND_AGENT_PROMPT.md §8: the hotel was
 * recorded by Rahul for Kshitiz, and the other four were recorded by the person
 * who paid, which is what makes them `confirmed`. See the note in the README.
 */
const EXPENSES = [
  {
    clientId: '0b0e6c1e-6a0f-4a55-9d0e-0f4b3a1c7f01',
    description: 'Hotel booking',
    amount: 500000,
    category: 'stay',
    paymentMethod: 'card',
    paidBy: 'K',
    addedBy: 'R',
    recordedAt: '2026-12-26T04:00:00.000Z',
    address: 'Mall Road, Manali',
    latitude: 32.2396,
    longitude: 77.1887,
    accuracyM: 18,
    photoSource: 'camera',
  },
  {
    clientId: '0b0e6c1e-6a0f-4a55-9d0e-0f4b3a1c7f02',
    description: 'Breakfast',
    amount: 60000,
    category: 'food',
    paymentMethod: 'upi',
    paidBy: 'S',
    addedBy: 'S',
    recordedAt: '2026-12-26T05:45:00.000Z',
    address: 'Mall Road, Manali',
    latitude: 32.2432,
    longitude: 77.1892,
    accuracyM: 10,
    photoSource: 'camera',
  },
  {
    clientId: '0b0e6c1e-6a0f-4a55-9d0e-0f4b3a1c7f03',
    description: 'Petrol',
    amount: 120000,
    category: 'travel',
    paymentMethod: 'card',
    paidBy: 'R',
    addedBy: 'R',
    recordedAt: '2026-12-26T08:00:00.000Z',
    address: 'Kullu',
    latitude: 31.9579,
    longitude: 77.1095,
    accuracyM: 15,
    photoSource: 'gallery',
  },
  {
    clientId: '0b0e6c1e-6a0f-4a55-9d0e-0f4b3a1c7f04',
    description: 'Paragliding',
    amount: 250000,
    category: 'activities',
    paymentMethod: 'cash',
    paidBy: 'A',
    addedBy: 'A',
    recordedAt: '2026-12-26T10:30:00.000Z',
    address: 'Solang Valley',
    latitude: 32.3166,
    longitude: 77.1571,
    accuracyM: 20,
    photoSource: 'camera',
  },
  {
    clientId: '0b0e6c1e-6a0f-4a55-9d0e-0f4b3a1c7f05',
    description: 'Dinner',
    amount: 50000,
    category: 'food',
    paymentMethod: 'upi',
    paidBy: 'S',
    addedBy: 'S',
    recordedAt: '2026-12-26T15:12:00.000Z',
    address: 'Old Manali',
    latitude: 32.253,
    longitude: 77.178,
    accuracyM: 12,
    photoSource: 'camera',
  },
];

const proofPhoto = async () => {
  const { default: sharp } = await import('sharp');
  return sharp({ create: { width: 480, height: 640, channels: 3, background: '#2c3e50' } })
    .jpeg()
    .toBuffer();
};

const ensurePeople = async () => {
  const byKey = new Map();

  for (const person of PEOPLE) {
    const existing = await User.findOne({ email: person.email });
    const user =
      existing ??
      (await userService.createUser({
        name: person.name,
        email: person.email,
        password: PASSWORD,
      }));
    byKey.set(person.key, user);
  }

  return byKey;
};

const ensureTrip = async (people) => {
  const owner = people.get('K');

  const existing = await Trip.findOne({ ownerId: owner._id, name: TRIP.name });
  const trip = existing ?? (await tripService.createTrip({ ownerId: owner._id, input: TRIP })).trip;

  for (const person of PEOPLE.filter((entry) => entry.key !== 'K')) {
    const user = people.get(person.key);
    const member = await memberService.findMembership({ tripId: trip._id, userId: user._id });
    if (!member) await memberService.addMember({ tripId: trip._id, userId: user._id });
  }

  return trip;
};

const ensureExpenses = async (trip, people) => {
  let created = 0;

  for (const spec of EXPENSES) {
    const addedBy = people.get(spec.addedBy);

    const already = await Expense.findOne({ addedBy: addedBy._id, clientId: spec.clientId });
    if (already) continue;

    const attachment = await attachmentService.upload({
      trip,
      userId: addedBy._id,
      file: { buffer: await proofPhoto() },
      source: spec.photoSource,
    });

    await expenseService.create({
      trip,
      userId: addedBy._id,
      input: {
        clientId: spec.clientId,
        description: spec.description,
        amount: spec.amount,
        currency: TRIP.currency,
        category: spec.category,
        paymentMethod: spec.paymentMethod,
        paidBy: people.get(spec.paidBy)._id,
        attachmentIds: [attachment._id],
        recordedAt: spec.recordedAt,
        location: {
          source: 'gps',
          latitude: spec.latitude,
          longitude: spec.longitude,
          accuracyM: spec.accuracyM,
          address: spec.address,
        },
        // Every expense is split equally across all five members.
        split: {
          method: 'equal',
          participants: PEOPLE.map((person) => ({ userId: people.get(person.key)._id })),
        },
      },
    });

    created += 1;
  }

  return created;
};

const report = async (trip) => {
  const view = await balanceService.forTrip({ trip });
  const balances = presentBalances(view);
  const nameOf = new Map(
    view.members.map(({ member, user }) => [String(member.userId), user?.name ?? null]),
  );
  const plan = presentPlan(planSettlements(view.balances), nameOf);

  console.log('\nGET /trips/:tripId/balances');
  console.log(JSON.stringify(balances, null, 2));

  console.log('\nGET /trips/:tripId/settlements/plan');
  console.log(JSON.stringify(plan, null, 2));

  console.log('\nAs money:');
  for (const member of balances.members) {
    console.log(`  ${member.name.padEnd(8)} ${formatPaise(member.net)}`);
  }
};

const run = async () => {
  await connectDatabase();

  const people = await ensurePeople();
  const trip = await ensureTrip(people);
  const created = await ensureExpenses(trip, people);

  const statuses = await Expense.find({ tripId: trip._id }).sort({ recordedAt: 1 });

  console.log(`Trip: ${trip.name} (${trip._id})`);
  console.log(`Members: ${PEOPLE.map((person) => person.name).join(', ')}`);
  console.log(`Expenses added this run: ${created}; total in trip: ${statuses.length}`);
  for (const expense of statuses) {
    console.log(`  ${expense.description.padEnd(14)} ${expense.status}`);
  }

  await report(trip);

  console.log(`\nSign in as any of them with the password: ${PASSWORD}`);
  await disconnectDatabase();
};

try {
  await run();
} catch (error) {
  console.error(error instanceof Error ? (error.stack ?? error.message) : error);
  process.exitCode = 1;
  await disconnectDatabase();
}

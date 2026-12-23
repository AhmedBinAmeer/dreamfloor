// Adds 50 demo lines to this week's Dreamfloor leaderboard, or removes them.
//
//   node seed.js            add (or refresh) the 50 demo lines
//   node seed.js --delete   remove every demo line
//
// It uses the Firebase Admin SDK with a service account key, which skips the
// security rules: the app itself can only write the signed-in user's line.
// Every demo document id starts with "demo_", so they are easy to remove and
// never clash with a real user id. The demo users have no login accounts.
//
// The app shows only one week (Monday to Sunday, UTC), so run this again
// after each Monday to show the demo lines in the new week.

const path = require('path');
const admin = require('firebase-admin');

const keyFile = path.join(__dirname, 'service-account.json');
admin.initializeApp({ credential: admin.credential.cert(require(keyFile)) });
const db = admin.firestore();
const leaderboard = db.collection('leaderboard');

// The same week id as lib/engine/leaderboard_engine.dart: that week's Monday.
function weekOf(now) {
  const day = (now.getUTCDay() + 6) % 7; // Monday 0 ... Sunday 6
  const monday = new Date(
    Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() - day),
  );
  return monday.toISOString().substring(0, 10);
}

// A seeded random generator, so every run makes the same 50 users.
function random(seed) {
  return () => {
    seed = (seed + 0x6d2b79f5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const first = [
  'ali', 'sara', 'hamza', 'ayesha', 'bilal', 'zara', 'usman', 'fatima',
  'omar', 'hira', 'saad', 'mahnoor', 'danish', 'iqra', 'faizan', 'noor',
  'raza', 'amna', 'talha', 'sana', 'moon', 'pixel', 'candle', 'bull',
  'bear', 'nova', 'echo', 'orbit', 'delta', 'zen',
];
const second = [
  'trades', 'fx', 'hodl', 'charts', 'pips', 'wolf', 'moon', 'swing',
  'scalps', 'dreams', 'coins', 'bot', 'pro', 'lab', 'king', 'queen',
];

// Different kinds of traders this week, so the list looks real:
// a few big winners, most near zero, a few who lost a lot.
const styles = [
  { share: 0.1, low: 8, high: 24 }, // lucky or bold
  { share: 0.3, low: 1.5, high: 8 }, // doing well
  { share: 0.35, low: -2, high: 1.5 }, // careful, little change
  { share: 0.15, low: -7, high: -2 }, // a bad week
  { share: 0.1, low: -18, high: -7 }, // took big risks and lost
];

function demoUsers(count) {
  const next = random(20261221);
  const names = new Set();
  const users = [];
  let style = 0;
  let inStyle = 0;
  for (let i = 0; i < count; i++) {
    // Move to the next style once this one has its share of the users.
    while (inStyle >= Math.round(styles[style].share * count) &&
        style < styles.length - 1) {
      style++;
      inStyle = 0;
    }
    inStyle++;
    let name;
    do {
      const a = first[Math.floor(next() * first.length)];
      const b = second[Math.floor(next() * second.length)];
      const n = Math.floor(next() * 100);
      name = `${a}_${b}${n}`; // e.g. hira_charts42: matches the app's rule
    } while (names.has(name) || name.length > 20);
    names.add(name);
    const { low, high } = styles[style];
    const percent = Math.round((low + next() * (high - low)) * 100) / 100;
    users.push({ id: `demo_${String(i + 1).padStart(2, '0')}`, name, percent });
  }
  return users;
}

async function removeDemo() {
  const all = await leaderboard.get();
  const batch = db.batch();
  let removed = 0;
  for (const doc of all.docs) {
    if (doc.id.startsWith('demo_')) {
      batch.delete(doc.ref);
      removed++;
    }
  }
  await batch.commit();
  console.log(`Removed ${removed} demo lines.`);
}

async function addDemo() {
  const week = weekOf(new Date());
  const batch = db.batch();
  for (const user of demoUsers(50)) {
    // Exactly the fields the app writes for a real user.
    batch.set(leaderboard.doc(user.id), {
      username: user.name,
      week,
      returnPercent: user.percent,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();
  console.log(`Added 50 demo lines for the week of ${week}.`);
}

(process.argv.includes('--delete') ? removeDemo() : addDemo())
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error.message);
    process.exit(1);
  });

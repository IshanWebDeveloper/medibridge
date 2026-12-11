import { readFileSync } from 'node:fs';
import { createInterface } from 'node:readline/promises';

const COLLECTIONS = ['medications', 'visits', 'appointments', 'doseLogs'];

function readFirebaseOptions() {
  const file = new URL('../app/lib/firebase_options.dart', import.meta.url);
  const dart = readFileSync(file, 'utf8');
  const android = dart.slice(dart.indexOf('static const FirebaseOptions android'));
  const apiKey = android.match(/apiKey: '([^']+)'/)?.[1];
  const projectId = android.match(/projectId: '([^']+)'/)?.[1];
  if (!apiKey || !projectId) throw new Error('Could not read apiKey and projectId from firebase_options.dart');
  return { apiKey, projectId };
}

function parseArgs(argv) {
  const args = { command: argv[0], yes: false };
  for (let i = 1; i < argv.length; i++) {
    if (argv[i] === '--yes') args.yes = true;
    else if (argv[i] === '--email') args.email = argv[++i];
    else if (argv[i] === '--password') args.password = argv[++i];
    else if (argv[i] === '--name') args.name = argv[++i];
  }
  args.name ??= process.env.SEED_NAME ?? 'Demo user';
  args.email ??= process.env.SEED_EMAIL;
  args.password ??= process.env.SEED_PASSWORD;
  return args;
}

async function authCall(apiKey, method, payload) {
  const res = await fetch(`https://identitytoolkit.googleapis.com/v1/accounts:${method}?key=${apiKey}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ ...payload, returnSecureToken: true }),
  });
  const body = await res.json();
  return { ok: res.ok, body, error: body.error?.message ?? String(res.status) };
}

async function signIn(apiKey, email, password) {
  const res = await authCall(apiKey, 'signInWithPassword', { email, password });
  if (!res.ok) return { error: res.error };
  return { token: res.body.idToken, uid: res.body.localId, name: res.body.displayName ?? '' };
}

async function createAccount(apiKey, email, password, name) {
  const res = await authCall(apiKey, 'signUp', { email, password });
  if (!res.ok) {
    if (res.error === 'EMAIL_EXISTS') throw new Error(`${email} already exists, but the password is wrong.`);
    throw new Error(`Could not create ${email}: ${res.error}`);
  }
  const update = await authCall(apiKey, 'update', { idToken: res.body.idToken, displayName: name });
  if (!update.ok) throw new Error(`Could not set the name: ${update.error}`);
  return { token: update.body.idToken ?? res.body.idToken, uid: res.body.localId, name };
}

async function signInOrCreate(apiKey, args) {
  const user = await signIn(apiKey, args.email, args.password);
  if (!user.error) return user;
  const notFound = ['INVALID_LOGIN_CREDENTIALS', 'EMAIL_NOT_FOUND'].includes(user.error);
  if (!notFound || args.command === 'delete') throw new Error(`Sign-in failed: ${user.error}`);
  console.log(`Could not sign in as ${args.email}, trying to create the account.`);
  const created = await createAccount(apiKey, args.email, args.password, args.name);
  console.log(`Created ${args.email} with the name "${args.name}".`);
  return created;
}

function toValue(v) {
  if (v === null || v === undefined) return { nullValue: null };
  if (v instanceof Date) return { timestampValue: v.toISOString() };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(toValue) } };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') {
    return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  }
  if (typeof v === 'object') return { mapValue: { fields: toFields(v) } };
  return { stringValue: String(v) };
}

function toFields(obj) {
  return Object.fromEntries(Object.entries(obj).map(([k, v]) => [k, toValue(v)]));
}

function firestore(projectId, token, uid) {
  const root = `projects/${projectId}/databases/(default)/documents`;
  const base = `https://firestore.googleapis.com/v1/${root}`;
  const headers = { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' };
  const userPath = `${root}/users/${uid}`;

  async function call(url, options = {}) {
    const res = await fetch(url, { headers, ...options });
    const body = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(`Firestore ${res.status}: ${body.error?.message ?? 'request failed'}`);
    return body;
  }

  async function commit(writes) {
    for (let i = 0; i < writes.length; i += 400) {
      await call(`${base}:commit`, {
        method: 'POST',
        body: JSON.stringify({ writes: writes.slice(i, i + 400) }),
      });
    }
  }

  async function listNames(collection) {
    const names = [];
    let pageToken = '';
    do {
      const url = `${base}/users/${uid}/${collection}?pageSize=300&mask.fieldPaths=__name__` +
        (pageToken ? `&pageToken=${encodeURIComponent(pageToken)}` : '');
      const body = await call(url);
      for (const doc of body.documents ?? []) names.push(doc.name);
      pageToken = body.nextPageToken ?? '';
    } while (pageToken);
    return names;
  }

  return {
    userPath,
    commit,
    listNames,
    setDoc: (path, data) => ({ update: { name: `${userPath}${path}`, fields: toFields(data) } }),
    deleteDoc: (name) => ({ delete: name }),
  };
}

const pad = (n) => String(n).padStart(2, '0');
const dateKey = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
const hhmm = (d) => `${pad(d.getHours())}:${pad(d.getMinutes())}`;

function dayOffset(days, hour = 0, minute = 0) {
  const now = new Date();
  return new Date(now.getFullYear(), now.getMonth(), now.getDate() + days, hour, minute);
}

function buildData(userName) {
  const clinicVisitId = 'seed-visit-clinic';
  const medications = [
    {
      id: 'seed-med-metformin',
      name: 'Metformin',
      purpose: 'Helps control blood sugar in type 2 diabetes',
      dose: '500 mg',
      amount: '1 tablet',
      instructions: 'After meals',
      times: ['08:00', '20:00'],
      startDate: dayOffset(-7),
      visitId: clinicVisitId,
    },
    {
      id: 'seed-med-amlodipine',
      name: 'Amlodipine',
      purpose: 'Lowers blood pressure',
      dose: '5 mg',
      amount: '1 tablet',
      instructions: '',
      times: ['08:00'],
      startDate: dayOffset(-7),
      visitId: clinicVisitId,
    },
    {
      id: 'seed-med-atorvastatin',
      name: 'Atorvastatin',
      purpose: 'Lowers cholesterol',
      dose: '20 mg',
      amount: '1 tablet',
      instructions: 'At night',
      times: ['22:00'],
      startDate: dayOffset(-7),
      visitId: clinicVisitId,
    },
    {
      id: 'seed-med-vitamin-d',
      name: 'Vitamin D3',
      purpose: 'Supplement',
      dose: '1000 IU',
      amount: '1 capsule',
      instructions: 'With lunch',
      times: ['13:00'],
      startDate: dayOffset(-3),
      visitId: null,
    },
  ].map((m) => ({ ...m, confirmed: true, createdAt: m.startDate }));

  const visits = [
    {
      id: clinicVisitId,
      title: 'Clinic visit',
      doctorName: 'Dr. A. Perera',
      visitDate: dayOffset(-7),
      kind: 'prescription',
      source: 'photo',
      status: 'ready',
      localPath: null,
      notes: '',
      summary:
        'A prescription for three daily medicines for blood sugar, blood pressure and ' +
        'cholesterol. Come back in 4 weeks with a fasting blood sugar report.',
      watchFor: [
        'Very low blood sugar: shaking, sweating, confusion',
        'Swelling of the face or trouble breathing',
        'Severe muscle pain or weakness',
      ],
      questions: [
        'How will I know the medicines are working?',
        'What should I do if I get side effects?',
        'Do I need to fast before the blood test?',
      ],
      medicines: [
        {
          name: 'Metformin',
          genericName: 'metformin',
          purpose: 'Helps control blood sugar in type 2 diabetes, together with diet and exercise.',
          dose: '500 mg · twice daily after meals',
          howToTake: 'One tablet twice a day, after meals.',
          sideEffects: 'Diarrhea, nausea, gas, stomach discomfort and headache.',
          source: 'openFDA',
        },
        {
          name: 'Amlodipine',
          genericName: 'amlodipine',
          purpose: 'Lowers high blood pressure.',
          dose: '5 mg · once daily, morning',
          howToTake: 'One tablet every morning.',
          sideEffects: 'Swollen ankles, flushing, tiredness and dizziness.',
          source: 'openFDA',
        },
        {
          name: 'Atorvastatin',
          genericName: 'atorvastatin',
          purpose: 'Lowers cholesterol to protect the heart.',
          dose: '20 mg · at night',
          howToTake: 'One tablet at night.',
          sideEffects: 'Muscle aches, joint pain and diarrhea.',
          source: 'ai',
        },
      ],
      error: '',
      createdAt: dayOffset(-7, 11, 0),
    },
    {
      id: 'seed-visit-lab',
      title: 'Fasting blood sugar',
      doctorName: 'Asiri Lab',
      visitDate: dayOffset(-20),
      kind: 'lab',
      source: 'manual',
      status: 'manual',
      localPath: null,
      notes: 'Fasting glucose 132 mg/dL. HbA1c 7.1%.',
      summary: '',
      watchFor: [],
      questions: [],
      medicines: [],
      error: '',
      createdAt: dayOffset(-20, 9, 0),
    },
    {
      id: 'seed-visit-failed',
      title: 'Pharmacy receipt',
      doctorName: '',
      visitDate: dayOffset(-1),
      kind: 'other',
      source: 'photo',
      status: 'failed',
      localPath: null,
      notes: '',
      summary: '',
      watchFor: [],
      questions: [],
      medicines: [],
      error: "Couldn't read this photo",
      createdAt: dayOffset(-1, 18, 0),
    },
  ];

  const appointments = [
    {
      id: 'seed-appt-next',
      dateTime: dayOffset(5, 10, 30),
      doctorName: 'Dr. A. Perera',
      place: 'Asiri Hospital',
      notes: 'Bring the fasting blood sugar report.',
      questions: [
        { text: 'How will I know the medicines are working?', asked: false },
        { text: 'Can I take paracetamol with these medicines?', asked: false },
      ],
    },
    {
      id: 'seed-appt-past',
      dateTime: dayOffset(-7, 9, 0),
      doctorName: 'Dr. A. Perera',
      place: 'Asiri Hospital',
      notes: 'First visit for blood sugar.',
      questions: [{ text: 'Do I need a blood test?', asked: true }],
    },
  ];

  const doseLogs = [];
  let i = 0;
  for (let day = -6; day <= -1; day++) {
    const date = dayOffset(day);
    for (const med of medications) {
      if (med.startDate > date) continue;
      for (const time of med.times) {
        i++;
        if (i % 11 === 7) continue;
        const [h, m] = time.split(':').map(Number);
        doseLogs.push({
          medicationId: med.id,
          date: dateKey(date),
          time,
          status: i % 9 === 4 ? 'skipped' : 'taken',
          loggedAt: dayOffset(day, h, m + 5 + (i % 10)),
        });
      }
    }
  }
  const now = new Date();
  if (hhmm(now) >= '08:05') {
    doseLogs.push({
      medicationId: 'seed-med-metformin',
      date: dateKey(now),
      time: '08:00',
      status: 'taken',
      loggedAt: dayOffset(0, 8, 5),
    });
  }

  const user = { name: userName || 'Demo user', theme: 'system', remindersOn: true };
  return { user, medications, visits, appointments, doseLogs };
}

async function deleteAll(db) {
  const writes = [];
  for (const collection of COLLECTIONS) {
    const names = await db.listNames(collection);
    writes.push(...names.map(db.deleteDoc));
    console.log(`  ${collection}: ${names.length} to delete`);
  }
  writes.push(db.deleteDoc(db.userPath));
  await db.commit(writes);
  console.log(`Deleted ${writes.length - 1} documents and the user document.`);
}

async function populate(db, userName) {
  const data = buildData(userName);
  const withoutId = ({ id, ...rest }) => rest;
  const writes = [
    db.setDoc('', data.user),
    ...data.medications.map((m) => db.setDoc(`/medications/${m.id}`, withoutId(m))),
    ...data.visits.map((v) => db.setDoc(`/visits/${v.id}`, withoutId(v))),
    ...data.appointments.map((a) => db.setDoc(`/appointments/${a.id}`, withoutId(a))),
    ...data.doseLogs.map((l) =>
      db.setDoc(`/doseLogs/${l.medicationId}_${l.date}_${l.time}`, l),
    ),
  ];
  await db.commit(writes);
  console.log(
    `Added ${data.medications.length} medicines, ${data.visits.length} visits, ` +
      `${data.appointments.length} appointments and ${data.doseLogs.length} dose logs.`,
  );
}

async function confirm(question) {
  const rl = createInterface({ input: process.stdin, output: process.stdout });
  const answer = await rl.question(`${question} Type "yes" to continue: `);
  rl.close();
  return answer.trim().toLowerCase() === 'yes';
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  const commands = ['populate', 'reset', 'delete'];
  if (!commands.includes(args.command) || !args.email || !args.password) {
    console.log(
      'Usage: node scripts/seed.mjs <populate|reset|delete> [--yes]\n' +
        '       [--email <email> --password <password>] [--name <name>]\n' +
        'Or set SEED_EMAIL, SEED_PASSWORD and SEED_NAME instead of the flags.\n' +
        'populate and reset create the account first if it does not exist.\n\n' +
        '  populate  add the demo data (overwrites the demo documents only)\n' +
        '  reset     delete all of this user\'s data, then add the demo data\n' +
        '  delete    delete all of this user\'s data',
    );
    process.exitCode = 1;
    return;
  }

  const { apiKey, projectId } = readFirebaseOptions();
  const { token, uid, name } = await signInOrCreate(apiKey, args);
  console.log(`Signed in as ${args.email} (${uid}) on ${projectId}.`);
  const db = firestore(projectId, token, uid);

  if (args.command !== 'populate' && !args.yes) {
    const ok = await confirm(`This deletes ALL MediBridge data for ${args.email}.`);
    if (!ok) {
      console.log('Cancelled.');
      return;
    }
  }

  if (args.command === 'delete' || args.command === 'reset') await deleteAll(db);
  if (args.command === 'populate' || args.command === 'reset') await populate(db, name);
}

main().catch((err) => {
  console.error(err.message);
  process.exitCode = 1;
});

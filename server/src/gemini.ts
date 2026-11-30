import { GoogleGenAI, Type } from '@google/genai';

const ai = new GoogleGenAI({ apiKey: process.env.GEMINI_API_KEY });
const MODEL = process.env.GEMINI_MODEL || 'gemini-3.1-flash-lite';

export interface Medicine {
  name: string;
  genericName: string;
  purpose: string;
  dose: string;
  howToTake: string;
  sideEffects: string;
  source: 'openFDA' | 'ai'; // where purpose and sideEffects came from
}

export interface Plan {
  summary: string;
  medicines: Medicine[];
  watchFor: string[];
  questions: string[];
}

// The whole job: read the document, then replace the AI's own medicine facts
// with plain-English versions of the official label wherever openFDA has one.
export async function translateDocument(file: Buffer, mimeType: string): Promise<Plan> {
  const plan = await readDocument(file, mimeType);
  return addOfficialInfo(plan);
}

// ---------------------------------------------------------------------------
// Step A: Gemini reads the photo or recording
// ---------------------------------------------------------------------------

const READ_PROMPT = `You help patients understand a prescription, lab report or consultation recording.
Only explain the medicines and results that appear in the attached file. For each medicine,
give its common, well-known purpose and common side effects. Do not diagnose the patient.
Do not suggest new medicines. Do not change any dose or timing from the file.
If something is unclear or unreadable, write "check with your pharmacist".
Use short, simple words that a non-medical person understands.
Write in plain English. Explain medical words instead of repeating them.
Return:
- summary: 2 to 4 sentences on what this document is about.
- medicines: one item per medicine in the file (empty list if there are none).
  genericName: the active ingredient's US generic name, lower case, no strength
  (for example "Glucophage 500" -> "metformin", "Panadol" or "paracetamol" -> "acetaminophen").
- watchFor: warning signs that mean the patient should contact a doctor.
- questions: exactly 3 questions the patient could ask at the next appointment.`;

// Tells Gemini the exact JSON shape to return.
const readSchema = {
  type: Type.OBJECT,
  properties: {
    summary: { type: Type.STRING },
    medicines: {
      type: Type.ARRAY,
      items: {
        type: Type.OBJECT,
        properties: {
          name: { type: Type.STRING },
          genericName: { type: Type.STRING },
          purpose: { type: Type.STRING },
          dose: { type: Type.STRING },
          howToTake: { type: Type.STRING },
          sideEffects: { type: Type.STRING },
        },
        required: ['name', 'genericName', 'purpose', 'dose', 'howToTake', 'sideEffects'],
      },
    },
    watchFor: { type: Type.ARRAY, items: { type: Type.STRING } },
    questions: { type: Type.ARRAY, items: { type: Type.STRING } },
  },
  required: ['summary', 'medicines', 'watchFor', 'questions'],
};

async function readDocument(file: Buffer, mimeType: string): Promise<Plan> {
  const response = await ai.models.generateContent({
    model: MODEL,
    contents: [
      {
        role: 'user',
        parts: [
          { text: READ_PROMPT },
          { inlineData: { mimeType, data: file.toString('base64') } },
        ],
      },
    ],
    config: {
      responseMimeType: 'application/json',
      responseSchema: readSchema,
      abortSignal: AbortSignal.timeout(30_000), // give up instead of hanging; the app shows Retry
    },
  });
  return checkPlan(JSON.parse(response.text ?? ''));
}

// Never trust the AI blindly: check every required field before sending it to the app.
function checkPlan(data: any): Plan {
  const isStringList = (value: unknown) =>
    Array.isArray(value) && value.every((item) => typeof item === 'string');

  if (typeof data?.summary !== 'string') throw new Error('summary missing');
  if (!Array.isArray(data.medicines)) throw new Error('medicines missing');
  if (!isStringList(data.watchFor)) throw new Error('watchFor missing');
  if (!isStringList(data.questions) || data.questions.length < 3) {
    throw new Error('need 3 questions');
  }
  for (const med of data.medicines) {
    for (const key of ['name', 'genericName', 'purpose', 'dose', 'howToTake', 'sideEffects']) {
      if (typeof med?.[key] !== 'string') throw new Error(`medicine.${key} missing`);
    }
  }

  return {
    summary: data.summary,
    medicines: data.medicines.map((med: Medicine) => ({ ...med, source: 'ai' })),
    watchFor: data.watchFor,
    questions: data.questions.slice(0, 3),
  };
}

// ---------------------------------------------------------------------------
// Step B: look up the official US label on openFDA (free, no key needed)
// ---------------------------------------------------------------------------

interface Label {
  indications: string;
  sideEffects: string;
}

const MAX_CHARS = 1500; // label sections can be 12,000+ characters; keep the prompt small

async function fetchLabel(genericName: string): Promise<Label | null> {
  const name = genericName.replace(/[^a-z0-9 -]/gi, '').trim();
  if (!name) return null;

  const search = encodeURIComponent(`openfda.generic_name:"${name}"`);
  let url = `https://api.fda.gov/drug/label.json?search=${search}&limit=20`;
  if (process.env.OPENFDA_API_KEY) url += `&api_key=${process.env.OPENFDA_API_KEY}`;

  try {
    const res = await fetch(url, { signal: AbortSignal.timeout(5000) });
    if (!res.ok) return null; // 404 means openFDA has no label for this name

    const data = await res.json();
    // Skip combination products ("SITAGLIPTIN AND METFORMIN"): we want the single medicine.
    const label = data.results?.find(
      (r: any) =>
        r.indications_and_usage &&
        (r.openfda?.generic_name ?? []).some((n: string) => !/\bAND\b|,/.test(n)),
    );
    if (!label) return null;

    const text = (section?: string[]) => (section ?? []).join(' ').slice(0, MAX_CHARS);
    return {
      indications: text(label.indications_and_usage),
      // Prescription labels have adverse_reactions; over-the-counter labels only have warnings.
      sideEffects: text(label.adverse_reactions ?? label.warnings),
    };
  } catch {
    return null; // timeout or network error: keep the AI's answer for this medicine
  }
}

// ---------------------------------------------------------------------------
// Step C: Gemini rewrites ONLY the label text into plain English
// ---------------------------------------------------------------------------

const rewriteSchema = {
  type: Type.OBJECT,
  properties: {
    medicines: {
      type: Type.ARRAY,
      items: {
        type: Type.OBJECT,
        properties: {
          purpose: { type: Type.STRING },
          sideEffects: { type: Type.STRING },
        },
        required: ['purpose', 'sideEffects'],
      },
    },
  },
  required: ['medicines'],
};

async function addOfficialInfo(plan: Plan): Promise<Plan> {
  // Look up every medicine at the same time, not one after another.
  const labels = await Promise.all(plan.medicines.map((med) => fetchLabel(med.genericName)));
  const found = plan.medicines
    .map((med, i) => ({ med, label: labels[i] }))
    .filter((item): item is { med: Medicine; label: Label } => item.label !== null);
  if (found.length === 0) return plan;

  const labelText = found
    .map(
      ({ med, label }, i) =>
        `Medicine ${i + 1}: ${med.genericName}\nUSES: ${label.indications}\nSIDE EFFECTS: ${label.sideEffects}`,
    )
    .join('\n\n');

  const prompt = `Below are extracts from official US drug labels. For each medicine, in the same order,
write in plain English for a patient, using ONLY facts from its extract:
- purpose: one or two short sentences on what it is used for.
- sideEffects: the most common side effects in one short sentence.
Do not add anything that is not in the extract.
Use everyday words: replace medical terms with what they mean
(for example "nasopharyngitis" -> "cold symptoms", "edema" -> "swelling").

${labelText}`;

  try {
    const response = await ai.models.generateContent({
      model: MODEL,
      contents: [{ role: 'user', parts: [{ text: prompt }] }],
      config: {
        responseMimeType: 'application/json',
        responseSchema: rewriteSchema,
        abortSignal: AbortSignal.timeout(15_000), // too slow: keep Step A's answers instead
      },
    });
    const rewritten = JSON.parse(response.text ?? '').medicines;
    if (!Array.isArray(rewritten) || rewritten.length !== found.length) return plan;

    found.forEach(({ med }, i) => {
      const r = rewritten[i];
      if (typeof r?.purpose === 'string' && typeof r?.sideEffects === 'string') {
        med.purpose = r.purpose;
        med.sideEffects = r.sideEffects;
        med.source = 'openFDA';
      }
    });
  } catch (err) {
    // The plan from Step A is still valid, so return it rather than failing the request.
    console.error('openFDA rewrite failed, keeping AI answers:', err);
  }
  return plan;
}

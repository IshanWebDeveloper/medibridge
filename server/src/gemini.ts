import { GoogleGenAI, Type } from '@google/genai';

const ai = new GoogleGenAI({ apiKey: process.env.GEMINI_API_KEY });
const MODEL = process.env.GEMINI_MODEL || 'gemini-3.1-flash-lite';

const LANGUAGE_NAMES: Record<string, string> = {
  en: 'English',
  si: 'Sinhala',
  ta: 'Tamil',
};

export interface Medicine {
  name: string;
  purpose: string;
  dose: string;
  howToTake: string;
  sideEffects: string;
}

export interface Plan {
  summary: string;
  medicines: Medicine[];
  watchFor: string[];
  questions: string[];
}

function buildPrompt(language: string): string {
  return `You help patients understand a prescription, lab report or consultation recording.
Only explain the medicines and results that appear in the attached file. For each medicine,
give its common, well-known purpose and common side effects. Do not diagnose the patient.
Do not suggest new medicines. Do not change any dose or timing from the file.
If something is unclear or unreadable, write "check with your pharmacist".
Use short, simple words that a non-medical person understands.
Write every text value in ${LANGUAGE_NAMES[language]}. Keep the JSON keys in English.
Return:
- summary: 2 to 4 sentences on what this document is about.
- medicines: one item per medicine in the file (empty list if there are none).
- watchFor: warning signs that mean the patient should contact a doctor.
- questions: exactly 3 questions the patient could ask at the next appointment.`;
}

// Tells Gemini the exact JSON shape to return.
const responseSchema = {
  type: Type.OBJECT,
  properties: {
    summary: { type: Type.STRING },
    medicines: {
      type: Type.ARRAY,
      items: {
        type: Type.OBJECT,
        properties: {
          name: { type: Type.STRING },
          purpose: { type: Type.STRING },
          dose: { type: Type.STRING },
          howToTake: { type: Type.STRING },
          sideEffects: { type: Type.STRING },
        },
        required: ['name', 'purpose', 'dose', 'howToTake', 'sideEffects'],
      },
    },
    watchFor: { type: Type.ARRAY, items: { type: Type.STRING } },
    questions: { type: Type.ARRAY, items: { type: Type.STRING } },
  },
  required: ['summary', 'medicines', 'watchFor', 'questions'],
};

export async function translateDocument(
  file: Buffer,
  mimeType: string,
  language: string,
): Promise<Plan> {
  const response = await ai.models.generateContent({
    model: MODEL,
    contents: [
      {
        role: 'user',
        parts: [
          { text: buildPrompt(language) },
          { inlineData: { mimeType, data: file.toString('base64') } },
        ],
      },
    ],
    config: {
      responseMimeType: 'application/json',
      responseSchema,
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
    for (const key of ['name', 'purpose', 'dose', 'howToTake', 'sideEffects']) {
      if (typeof med?.[key] !== 'string') throw new Error(`medicine.${key} missing`);
    }
  }

  return {
    summary: data.summary,
    medicines: data.medicines,
    watchFor: data.watchFor,
    questions: data.questions.slice(0, 3),
  };
}

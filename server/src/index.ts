import express, { type NextFunction, type Request, type Response } from 'express';
import multer from 'multer';
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { translateDocument } from './gemini.js';

// Only the project ID is needed to check ID tokens. No service account key file.
initializeApp({ projectId: process.env.FIREBASE_PROJECT_ID });

// Keep the file in memory (nothing is written to disk) and reject anything over 4 MB.
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 4 * 1024 * 1024 },
});

const app = express();

// Step 1: only logged-in Firebase users may use the Gemini quota.
async function requireAuth(req: Request, res: Response, next: NextFunction) {
  const header = req.headers.authorization ?? '';
  if (!header.startsWith('Bearer ')) {
    res.status(401).json({ error: 'Missing Firebase ID token' });
    return;
  }
  try {
    const decoded = await getAuth().verifyIdToken(header.slice(7));
    res.locals.uid = decoded.uid;
    next();
  } catch {
    res.status(401).json({ error: 'Invalid or expired Firebase ID token' });
  }
}

app.post('/api/translate', requireAuth, upload.single('file'), async (req, res) => {
  // Step 2: check the inputs.
  const file = req.file;
  const { type, language } = req.body;

  if (!file) {
    res.status(400).json({ error: 'No file uploaded (field name must be "file")' });
    return;
  }
  if (type !== 'photo' && type !== 'audio') {
    res.status(400).json({ error: 'type must be "photo" or "audio"' });
    return;
  }
  if (language !== 'en' && language !== 'si' && language !== 'ta') {
    res.status(400).json({ error: 'language must be "en", "si" or "ta"' });
    return;
  }
  const expectedPrefix = type === 'photo' ? 'image/' : 'audio/';
  if (!file.mimetype.startsWith(expectedPrefix)) {
    res.status(400).json({ error: `File must be ${expectedPrefix}*, got ${file.mimetype}` });
    return;
  }

  // Steps 3 and 4: ask Gemini, then check the JSON it returns.
  try {
    const plan = await translateDocument(file.buffer, file.mimetype, language);
    res.json(plan);
  } catch (err) {
    console.error('Translate failed:', err);
    res.status(500).json({ error: 'Could not read this document. Please try again.' });
  }
});

// Errors thrown by multer end up here.
app.use((err: unknown, _req: Request, res: Response, _next: NextFunction) => {
  if (err instanceof multer.MulterError && err.code === 'LIMIT_FILE_SIZE') {
    res.status(413).json({ error: 'File is too large (max 4 MB)' });
    return;
  }
  if (err instanceof multer.MulterError) {
    res.status(400).json({ error: err.message });
    return;
  }
  console.error('Unexpected error:', err);
  res.status(500).json({ error: 'Server error' });
});

// Vercel runs the exported app as one function, so there is no app.listen().
export default app;

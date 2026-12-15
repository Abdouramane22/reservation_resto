import { access, readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const toolsDir = path.dirname(fileURLToPath(import.meta.url));
const firebaseDir = path.resolve(toolsDir, '..');
const rootDir = path.resolve(firebaseDir, '..');

async function readJson(file) {
  return JSON.parse(await readFile(file, 'utf8'));
}

const firebaseConfig = await readJson(path.join(rootDir, 'firebase.json'));
const functionsPackage = await readJson(path.join(rootDir, 'functions/package.json'));
const indexes = await readJson(path.join(rootDir, 'firestore.indexes.json'));
const example = await readJson(path.join(firebaseDir, 'env.example.json'));
const packageJson = await readJson(path.join(firebaseDir, 'package.json'));

if (firebaseConfig.firestore?.rules !== 'firestore.rules') {
  throw new Error('firebase.json must point to firestore.rules');
}
if (firebaseConfig.firestore?.indexes !== 'firestore.indexes.json') {
  throw new Error('firebase.json must point to firestore.indexes.json');
}
if (firebaseConfig.functions?.source !== 'functions' ||
    functionsPackage.engines?.node !== '22') {
  throw new Error('Firebase Functions must use the functions source and Node.js 22');
}
await access(path.join(rootDir, 'functions/index.js'));
await access(path.join(rootDir, 'functions/package-lock.json'));
for (const file of [firebaseConfig.firestore.rules, firebaseConfig.firestore.indexes]) {
  await access(path.join(rootDir, file));
}
if (!Array.isArray(indexes.indexes) || !Array.isArray(indexes.fieldOverrides)) {
  throw new Error('firestore.indexes.json has an invalid structure');
}
for (const key of [
  'FIREBASE_API_KEY',
  'FIREBASE_APP_ID',
  'FIREBASE_PROJECT_ID',
  'FIREBASE_MESSAGING_SENDER_ID',
]) {
  if (typeof example[key] !== 'string' || !example[key]) {
    throw new Error(`env.example.json is missing ${key}`);
  }
}
if (!packageJson.scripts?.['test:rules']) {
  throw new Error('firebase/package.json is missing the test:rules script');
}
if (!packageJson.scripts?.['test:notifications']) {
  throw new Error('firebase/package.json is missing the test:notifications script');
}
if (firebaseConfig.emulators?.firestore?.port !== 8080 ||
    firebaseConfig.emulators?.auth?.port !== 9099) {
  throw new Error('Firebase emulator ports must match the app setup (Firestore 8080, Auth 9099)');
}

console.log('Firebase JSON, rules/index paths and emulator ports are valid.');

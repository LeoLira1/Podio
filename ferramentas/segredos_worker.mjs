// Monta o arquivo temporário de segredos do Worker. Na cópia de teste, os PINs
// são sorteados na hora: os PINs de verdade não saem da API de verdade.
import { randomInt } from 'node:crypto';
import { PINS } from '../api/src/participantes.js';

const teste = process.argv[2] === 'teste';
const s = {};
for (const n of ['TURSO_DATABASE_URL', 'TURSO_AUTH_TOKEN']) s[n] = process.env[n].trim();
for (const n of PINS) s[n] = teste ? String(randomInt(1e6)).padStart(6, '0') : process.env[n].trim();
process.stdout.write(JSON.stringify(s));

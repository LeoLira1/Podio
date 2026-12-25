// Turso de mentira para os testes: mesmo protocolo HTTP, sobre SQLite em memória.
import { DatabaseSync } from 'node:sqlite';

export function tursoFalso() {
  const db = new DatabaseSync(':memory:');
  const tipo = (v) => (v === null ? { type: 'null' } : typeof v === 'number' ? { type: 'integer', value: String(v) } : { type: 'text', value: v });
  const cumpre = (c, ok) => (!c ? true : c.type === 'ok' ? ok[c.step] : c.type === 'not' ? !cumpre(c.cond, ok) : false);
  const atender = (corpo) => {
    const { steps } = corpo.requests[0].batch;
    const ok = [], step_results = [], step_errors = [];
    steps.forEach((s, i) => {
      ok[i] = false; step_results[i] = null; step_errors[i] = null;
      if (!cumpre(s.condition, ok)) return;
      try {
        const st = db.prepare(s.stmt.sql);
        const linhas = st.all(...(s.stmt.args ?? []).map((a) => (a.type === 'null' ? null : a.type === 'integer' ? Number(a.value) : a.value)));
        const cols = st.columns().map((c) => ({ name: c.name }));
        step_results[i] = { cols, rows: linhas.map((l) => cols.map((c) => tipo(l[c.name]))), affected_row_count: 0 };
        ok[i] = true;
      } catch (e) { step_errors[i] = { message: e.message }; }
    });
    return { results: [{ type: 'ok', response: { type: 'batch', result: { step_results, step_errors } } }, { type: 'ok', response: { type: 'close' } }] };
  };
  return { db, buscar: async (_url, { body }) => new Response(JSON.stringify(atender(JSON.parse(body)))) };
}

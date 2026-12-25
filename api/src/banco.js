// Conversa com o Turso pela API HTTP (Hrana v2). Sem dependências.
// Nos comandos, {nome} vira o nome da tabela; os testes usam tabelas "teste_".
const paraTurso = (v) =>
  v === null || v === undefined ? { type: 'null' }
    : typeof v === 'number' ? { type: 'integer', value: String(v) }
      : { type: 'text', value: String(v) };
const deTurso = (c) => (c.type === 'null' ? null : c.type === 'integer' ? Number(c.value) : c.value);

export function abrirBanco({ url, token, prefixo = '', buscar = fetch }) {
  const endereco = `${url.trim().replace(/^(libsql|wss?):\/\//, 'https://').replace(/\/+$/, '')}/v2/pipeline`;

  /** Executa todos os comandos em uma transação e devolve as linhas de cada um. */
  async function lote(comandos) {
    const passo = ([sql, ...args]) => ({ sql: sql.replace(/\{(\w+)\}/g, `${prefixo}$1`), args: args.map(paraTurso), want_rows: true });
    const steps = [{ stmt: { sql: 'BEGIN' } }];
    comandos.forEach((c, i) => steps.push({ condition: { type: 'ok', step: i }, stmt: passo(c) }));
    const fim = steps.length;
    steps.push({ condition: { type: 'ok', step: fim - 1 }, stmt: { sql: 'COMMIT' } });
    steps.push({ condition: { type: 'not', cond: { type: 'ok', step: fim } }, stmt: { sql: 'ROLLBACK' } });

    const r = await buscar(endereco, {
      method: 'POST',
      headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token.trim()}` } : {}) },
      body: JSON.stringify({ requests: [{ type: 'batch', batch: { steps } }, { type: 'close' }] }),
    });
    if (!r.ok) throw new Error(`Turso respondeu ${r.status}`);
    const res = (await r.json()).results[0];
    if (res.type !== 'ok') throw new Error(`Turso: ${res.error?.message}`);
    const { step_results: resultados, step_errors: erros } = res.response.result;
    const erro = erros.slice(0, fim + 1).find(Boolean);
    if (erro) throw new Error(`Turso: ${erro.message}`);
    return resultados.slice(1, fim).map((s) =>
      s.rows.map((linha) => Object.fromEntries(linha.map((c, i) => [s.cols[i].name, deTurso(c)]))));
  }
  return { lote };
}

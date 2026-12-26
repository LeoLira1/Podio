// Datas são sempre texto "AAAA-MM-DD" no fuso de São Paulo.
const formato = new Intl.DateTimeFormat('en-CA', {
  timeZone: 'America/Sao_Paulo', year: 'numeric', month: '2-digit', day: '2-digit',
});

export const dataSP = (ms) => formato.format(new Date(ms));
const paraMs = (d) => Date.parse(`${d}T00:00:00Z`);
const deMs = (ms) => new Date(ms).toISOString().slice(0, 10);
export const somar = (d, n) => deMs(paraMs(d) + n * 86400000);
export const numeroDoDia = (d) => Math.round(paraMs(d) / 86400000);
/** 0 = segunda ... 6 = domingo */
export const diaDaSemana = (d) => (new Date(paraMs(d)).getUTCDay() + 6) % 7;
export const mesSeguinte = (mes) => mesDe(somar(fimDoMes(mes), 1));
export const fimDeSemana = (d) => diaDaSemana(d) > 4;
export const segundaDe = (d) => somar(d, -diaDaSemana(d));
export const valida = (d) =>
  typeof d === 'string' && /^20\d\d-\d\d-\d\d$/.test(d) && !Number.isNaN(paraMs(d)) && deMs(paraMs(d)) === d;
/** "AAAA-MM" */
export const mesDe = (d) => d.slice(0, 7);
export const mesValido = (m) => typeof m === 'string' && valida(`${m}-01`);
export const fimDoMes = (m) => somar(`${mesDe(somar(`${m}-01`, 31))}-01`, -1);
export const intervalo = (de, ate) => {
  const r = [];
  for (let d = de; d <= ate; d = somar(d, 1)) r.push(d);
  return r;
};

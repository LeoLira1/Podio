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

// ---------------------------------------------------------------- feriados

/** Feriado nacional conta como descanso a partir daqui; dias anteriores não mudam. */
export const PRIMEIRO_FERIADO = '2027-01-01';
const FIXOS = {
  '01-01': 'Ano-Novo', '04-21': 'Tiradentes', '05-01': 'Dia do Trabalho', '09-07': 'Independência do Brasil', '10-12': 'Nossa Senhora Aparecida',
  '11-02': 'Finados', '11-15': 'Proclamação da República', '11-20': 'Consciência Negra', '12-25': 'Natal',
};
/** Domingo de Páscoa (calendário gregoriano). */
export function pascoa(ano) {
  const a = ano % 19, b = Math.floor(ano / 100), c = ano % 100;
  const h = (19 * a + b - Math.floor(b / 4) - Math.floor((b - Math.floor((b + 8) / 25) + 1) / 3) + 15) % 30;
  const l = (32 + 2 * (b % 4) + 2 * Math.floor(c / 4) - h - (c % 4)) % 7;
  const m = Math.floor((a + 11 * h + 22 * l) / 451);
  const n = h + l - 7 * m + 114;
  return `${ano}-${String(Math.floor(n / 31)).padStart(2, '0')}-${String((n % 31) + 1).padStart(2, '0')}`;
}
/** Nome do feriado nacional, ou nulo. */
export function feriado(d) {
  if (d < PRIMEIRO_FERIADO) return null;
  return FIXOS[d.slice(5)] ?? (d === somar(pascoa(Number(d.slice(0, 4))), -2) ? 'Sexta-feira Santa' : null);
}
/** A única conta que decide se o dia é de descanso: sábado, domingo ou feriado nacional. */
export const descanso = (d) => fimDeSemana(d) || feriado(d) !== null;
/** O próximo dia que vale, depois de `d`. */
export const proximoUtil = (d) => {
  let x = somar(d, 1);
  while (descanso(x)) x = somar(x, 1);
  return x;
};

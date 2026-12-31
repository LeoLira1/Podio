// Gera, a partir do layout aprovado: as imagens de comparação dos testes, os
// ícones e o banner da TV. Uso: node docs/gerar_imagens.js (precisa do playwright).
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const res = path.join(__dirname, '../app/android/app/src/main/res');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 360, height: 640 }, deviceScaleFactor: 3 });
  await p.goto('file://' + path.join(__dirname, 'layout.html'));
  await p.evaluate(() => document.fonts.ready);
  await (await p.$('.tv')).screenshot({ path: path.join(__dirname, 'layout.png') });
  // Depois que o Flávio entra: 4 lugares no pódio e três pessoas no calendário.
  const telas = [
    ['layout_quatro.html', 'layout_quatro', 360, 3, '.tv'], ['layout_tv.html', 'layout_tv', 960, 2, '.tv'],
    ['calendario.html#2', 'calendario', 360, 3, '.w'], ['calendario.html', 'calendario_tres', 360, 3, '.w'],
    ['calendario_tv.html#2', 'calendario_tv', 960, 2, '.tv'], ['calendario_tv.html', 'calendario_tv_tres', 960, 2, '.tv'],
  ];
  for (const [arquivo, nome, width, deviceScaleFactor, parte] of telas) {
    const q = await b.newPage({ viewport: { width, height: 540 }, deviceScaleFactor });
    await q.goto(`file://${path.join(__dirname, arquivo)}`);
    await q.evaluate(() => document.fonts.ready);
    await (await q.$(parte)).screenshot({ path: path.join(__dirname, `${nome}.png`) });
    await q.close();
  }
  // Escalada: o HTML do modelo, parado em alguns momentos, com sorteio fixo. As
  // cenas dele vão para um arquivo, para o app desenhar exatamente as mesmas.
  const esc = await b.newPage({ viewport: { width: 984, height: 700 } });
  await esc.addInitScript(() => { let s = 12345; Math.random = () => (s = (s * 16807) % 2147483647) / 2147483647; });
  await esc.route('**/escalada.html', (r) => r.fulfill({
    contentType: 'text/html',
    body: fs.readFileSync(path.join(__dirname, 'escalada.html'), 'utf8').replace('font-family:system-ui,-apple-system,', 'font-family:')
      .replace(/zera\(\);\nif\(calmo\).*else toca\(\);/, 'window.modelo={B,zera,passo,pinta,tempo:()=>tp};'),
  }));
  await esc.goto('file://' + path.join(__dirname, 'escalada.html'));
  await esc.evaluate(() => document.fonts.load('500 35px "Open Sans"'));
  const B = await esc.evaluate(() => modelo.B);
  // Início de cada cena, e um instante no meio de cenas bem diferentes.
  const comeco = B.map((_, i) => B.slice(0, i).reduce((n, x) => n + x.d, 0));
  const cena = (f) => B.findIndex(f);
  const instantes = [[0, 1.2], [cena((x) => x.falta), 2.2], [cena((x) => x.estrela), 1.1], [cena((x) => x.premio), 1], [cena((x) => x.fala), 1.5], [B.length - 1, 4]].map(([i, t]) => Math.round((comeco[i] + t) * 40));
  await esc.evaluate(() => modelo.zera());
  let feito = 0;
  for (const [i, n] of [...instantes].sort((x, y) => x - y).entries()) {
    const png = await esc.evaluate((k) => { for (let j = 0; j < k; j++) modelo.passo(1 / 40); modelo.pinta(); return document.getElementById('cv').toDataURL(); }, n - feito);
    feito = n;
    fs.writeFileSync(path.join(__dirname, `escalada_${i + 1}.png`), Buffer.from(png.split(',')[1], 'base64'));
  }
  fs.writeFileSync(path.join(__dirname, 'escalada_cenas.json'), JSON.stringify({ passos: [...instantes].sort((x, y) => x - y), cenas: B }));
  for (const nome of ['leo_velhinho', 'fran_velhinha', 'flavio', 'flavio_velhinho']) {
    const q = await b.newPage({ viewport: { width: 84, height: 84 }, deviceScaleFactor: 4 });
    await q.setContent(`<body style="margin:0;background:#14161c">${fs.readFileSync(path.join(__dirname, `${nome}.svg.txt`), 'utf8').replace('<svg ', '<svg width="84" height="84" style="display:block" ')}`);
    await q.screenshot({ path: path.join(__dirname, `${nome}.png`) });
  }
  const [sofa, coroa, fran] = await p.evaluate(() => ['sofa', 'coroa', 'fran'].map((i) => document.getElementById(i).outerHTML));
  const leo = fs.readFileSync(path.join(__dirname, 'leo_acordado.svg.txt'), 'utf8');
  const foto = async (corpo, w, h, saida, transparente) => {
    const q = await b.newPage({ viewport: { width: w, height: h } });
    await q.setContent(`<body style="margin:0;${transparente ? '' : 'background:#14161c'}">${corpo}`);
    await q.screenshot({ path: saida, omitBackground: transparente });
    await q.close();
  };
  const marca = `<g transform="translate(-108,82)">${coroa}</g>${sofa}`;
  for (const [d, k] of [['mdpi', 1], ['hdpi', 1.5], ['xhdpi', 2], ['xxhdpi', 3], ['xxxhdpi', 4]]) {
    const svg = (n, vb) => `<svg width="${n}" height="${n}" viewBox="${vb}" style="display:block">${marca}</svg>`;
    await foto(svg(48 * k, '0 93 124 124'), 48 * k, 48 * k, `${res}/mipmap-${d}/ic_launcher.png`);
    await foto(svg(108 * k, '-33 60 190 190'), 108 * k, 108 * k, `${res}/mipmap-${d}/ic_frente.png`, true);
  }
  const no = (g, x, y, s) => `<g transform="translate(${x},${y}) scale(${s})">${g.replace(/ transform="[^"]*"/, '')}</g>`;
  await foto(`<svg width="320" height="180" style="display:block;font-family:'Open Sans'">
    ${no(leo, 18, 82, 1)}${no(fran, 218, 82, 1)}
    <g transform="translate(98,-31)"><g transform="translate(-108,82)">${coroa}</g>${sofa}</g>
    <text x="160" y="54" text-anchor="middle" font-size="40" font-weight="700" fill="#FAC775">Pódio</text></svg>`, 320, 180, `${res}/drawable-xhdpi/banner.png`);
  await b.close();
})();

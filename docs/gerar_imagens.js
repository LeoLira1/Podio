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
  const cal = await b.newPage({ viewport: { width: 360, height: 640 }, deviceScaleFactor: 3 });
  await cal.goto('file://' + path.join(__dirname, 'calendario.html'));
  await cal.evaluate(() => document.fonts.ready);
  await (await cal.$('.w')).screenshot({ path: path.join(__dirname, 'calendario.png') });
  const tv = await b.newPage({ viewport: { width: 960, height: 540 }, deviceScaleFactor: 2 });
  await tv.goto('file://' + path.join(__dirname, 'calendario_tv.html'));
  await tv.evaluate(() => document.fonts.ready);
  await tv.screenshot({ path: path.join(__dirname, 'calendario_tv.png') });
  for (const nome of ['leo_velhinho', 'fran_velhinha']) {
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

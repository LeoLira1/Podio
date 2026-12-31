# Pódio

Desafio de academia entre o Leo, a Fran, o Flávio e o Sofá. Um APK só para os celulares e a Google TV.

**Baixar:** [última versão do podio.apk](https://github.com/LeoLira1/Podio/releases/latest/download/podio.apk)

## Instalar

- **Celular:** abra o link acima no Chrome, baixe e toque no arquivo. Se o Android pedir, permita
  "instalar apps desconhecidos" para o Chrome.
- **Google TV:** instale o app "Downloader" pela Play Store da TV, permita que ele instale apps
  desconhecidos e abra o link do APK nele.
- **Atualizar:** instale a versão nova por cima. Não precisa desinstalar nem digitar o PIN de novo.

## Como funciona

App Flutter (`app/`) → API na Cloudflare (`api/`) → banco Turso `podio`.
Só a API fala com o banco, e só ela calcula pontos, faltas e ordem.

- O desafio vale de segunda a sexta. Treino: +10. Falta: -10, e +10 para o Sofá. Conta depois da meia-noite.
- Sábado, domingo e feriado nacional são descanso, nunca falta. Treinar neles dá uma estrela, sem ponto.
  Os feriados saem de uma função só, em `api/src/datas.js`; tocar no dia mostra o nome.
- Pessoas com os mesmos pontos (duas ou três) dividem a colocação, a coroa e o título da semana.
- "Meta semanal" (em Configurações) dá `5 - meta` folgas por semana. A semana de 21/12/2026 foi de teste e não tem faltas.
- Doente e viagem justificam o dia. Preguiça é falta confessada.
- Domingo sai o campeão; segunda zera os pontos.
- Com 3 faltas ou mais na semana, o avatar vira velhinho até segunda ou até uma correção.
- O calendário (`GET /calendario?mes=AAAA-MM`) usa a mesma conta de faltas do pódio.
- Os desafios estão **escondidos, não apagados**. Para voltar, ligue as duas chaves: `chaves.desafios`
  em `api/src/participantes.js` e `desafiosLigados` em `app/lib/participantes.dart`. O que já foi
  cumprido continua valendo ponto e degrau. No lugar deles, a caixa amarela mostra uma provocação.

### Participantes

Há uma lista na API (`api/src/participantes.js`) e uma no app (`app/lib/participantes.dart`), com nome,
artigo, cores, avatares e ordem. Pessoa nova = uma linha em cada lista, os dois avatares e o segredo
`PIN_<NOME>` (no workflow e em `ferramentas/conferir_segredos.sh`).

- A pessoa só entra no jogo no primeiro login. Antes disso, o pódio tem um lugar a menos.
- Com 4 lugares, o 4º fica no chão, à direita, sem degrau.
- O app novo manda `x-podio-versao`. Sem isso, a API responde no formato antigo, com o pódio de 3.

### Escalada do mês

Uma montanha de 16 degraus (`TOPO` em `api/src/regras.js`), com acampamentos em 4, 8 e 12. A conta é a
mesma do pódio e do calendário, em `GET /escalada?mes=AAAA-MM`.

- Treino de segunda a sexta sobe 1. Falta sobe o Sofá. Ninguém desce, a não ser que um
  dia seja corrigido. Fim de semana e feriado só dão estrela.
- Vence quem chegar primeiro ao topo, ou quem estiver mais alto no fim do mês. Duas ou três pessoas
  podem vencer juntas e dividem a bandeira; empatadas com o Sofá, ganham dele. Dezembro de 2026 é aquecimento, sem vencedor.
- Na TV: seta para a esquerda no pódio. OK toca e pausa o filme do mês. Depois de um treino ou de uma
  falta ela abre sozinha por uns 12 segundos (dá para desligar em Configurações).
- No celular: botão "Escalada". Deitado, ocupa a tela toda. Abre sozinha depois de "Fui na academia hoje"
  e, ao abrir o app, quando alguém subiu desde a última vez que aquele celular mostrou a montanha.
  Cada novidade aparece uma vez, em até uns 15 segundos. Voltar pula; tocar na montanha faz ficar.
- Só o topo tem prêmio, trocado em Configurações; as bandeiras de cada mês ficam em Títulos.
- Os exemplos da demonstração são gerados por `node api/scripts/escalada_demo.mjs`, com a conta da API.

## Segredos (Settings → Secrets and variables → Actions)

| Nome | O que é |
|---|---|
| `TURSO_DATABASE_URL` | endereço do banco `podio` |
| `TURSO_AUTH_TOKEN` | chave do banco `podio` |
| `CLOUDFLARE_API_TOKEN` | chave da Cloudflare (modelo "Edit Cloudflare Workers") |
| `CLOUDFLARE_ACCOUNT_ID` | número da conta Cloudflare |
| `PIN_LEO`, `PIN_FRAN`, `PIN_FLAVIO`, `PIN_TV` | PINs de 6 números |
| `ASSINATURA_FRASE` | frase secreta que assina o APK. **Guarde e nunca mude.** |

Cada envio ao GitHub testa tudo. Com os segredos prontos, também cria as tabelas, faz o teste do
caminho completo em uma cópia separada, apaga os dados de teste, publica a API e o APK.
Para publicar de novo à mão: **Actions → Testar e publicar o Pódio → Run workflow**.

## Layout

Os desenhos aprovados ficam em `docs/`, e um teste compara o app com eles
(as imagens saem de `node docs/gerar_imagens.js`):

| Tela | Leo, Fran e Sofá | Com o Flávio |
|---|---|---|
| Pódio no celular | `layout.html` | `layout_quatro.html` |
| Pódio na TV | mesmas peças, deitadas (`medidasTv` em `app/lib/podio/pintor.dart`) | `layout_tv.html` |
| Calendário no celular | `calendario.html#2` | `calendario.html` |
| Calendário na TV | `calendario_tv.html#2` | `calendario_tv.html` |

`escalada.html` é o da Escalada. Os avatares do Flávio estão em `flavio.svg.txt` e `flavio_velhinho.svg.txt`.

#!/usr/bin/env bash
# Diz quais segredos faltam ou parecem errados, sem nunca mostrar o conteúdo.
faltam=0
ruim() { echo "- $1" | tee -a "$GITHUB_STEP_SUMMARY"; faltam=1; }
echo "## Segredos" >> "$GITHUB_STEP_SUMMARY"
for n in TURSO_DATABASE_URL TURSO_AUTH_TOKEN CLOUDFLARE_API_TOKEN CLOUDFLARE_ACCOUNT_ID PIN_LEO PIN_FRAN PIN_FLAVIO PIN_TV ASSINATURA_FRASE; do
  [ -n "${!n}" ] || ruim "Falta criar: $n"
done
for n in PIN_LEO PIN_FRAN PIN_FLAVIO PIN_TV; do
  v=$(tr -d '[:space:]' <<<"${!n}")
  [ -z "$v" ] || [[ "$v" =~ ^[0-9]{6}$ ]] || ruim "$n precisa ter exatamente 6 números"
done
# Trava de segurança: só aceita o banco chamado "podio", nunca outro banco seu.
[ -z "$TURSO_DATABASE_URL" ] || [[ "$(tr -d '[:space:]' <<<"$TURSO_DATABASE_URL")" =~ ^(libsql|https)://podio-[a-z0-9.-]+$ ]] || ruim "TURSO_DATABASE_URL precisa ser do banco podio (libsql://podio-...)"
[ -z "$CLOUDFLARE_ACCOUNT_ID" ] || [[ "$(tr -d '[:space:]' <<<"$CLOUDFLARE_ACCOUNT_ID")" =~ ^[0-9a-f]{32}$ ]] || ruim "CLOUDFLARE_ACCOUNT_ID precisa ter 32 letras e números"
[ -z "$ASSINATURA_FRASE" ] || [ ${#ASSINATURA_FRASE} -ge 20 ] || ruim "ASSINATURA_FRASE precisa ter pelo menos 20 letras"
if [ $faltam = 0 ]; then
  echo "Tudo certo com os segredos." | tee -a "$GITHUB_STEP_SUMMARY"
  echo "prontos=sim" >> "$GITHUB_OUTPUT"
else
  echo "O app só é publicado quando todos estiverem prontos." | tee -a "$GITHUB_STEP_SUMMARY"
  echo "prontos=nao" >> "$GITHUB_OUTPUT"
fi

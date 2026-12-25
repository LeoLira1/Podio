#!/usr/bin/env bash
# Descobre (ou cria) o endereço workers.dev da conta e protege Workers alheios.
set -euo pipefail
TOKEN=$(tr -d '[:space:]' <<<"$TOKEN"); CONTA=$(tr -d '[:space:]' <<<"$CONTA")
api="https://api.cloudflare.com/client/v4/accounts/$CONTA/workers"
cf() { curl -sS -H "Authorization: Bearer $TOKEN" -H 'content-type: application/json' "$@"; }
r=$(cf "$api/scripts")
jq -e '.success' <<<"$r" > /dev/null || { echo "::error::A Cloudflare não aceitou o CLOUDFLARE_API_TOKEN ou o CLOUDFLARE_ACCOUNT_ID. $(jq -r '.errors[0].message // ""' <<<"$r")"; exit 1; }
sub=$(cf "$api/subdomain" | jq -r '.result.subdomain // empty')
if [ -z "$sub" ]; then
  sub="podio-$(openssl rand -hex 4)"
  cf -X PUT "$api/subdomain" -d "{\"subdomain\":\"$sub\"}" | jq -e '.success' > /dev/null || { echo "::error::Não consegui criar o endereço workers.dev."; exit 1; }
fi
# Se já existir um Worker com o nosso nome feito para outra coisa, não mexe nele.
if jq -e '.result[] | select(.id == "podio-api")' <<<"$r" > /dev/null; then
  cf "$api/scripts/podio-api/settings" | jq -e '[.result.bindings[]?.name] | index("PIN_LEO")' > /dev/null \
    || { echo "::error::Já existe um Worker podio-api que não é deste app. Nada foi alterado."; exit 1; }
fi
{ echo "SUBDOMINIO=$sub"; echo "CLOUDFLARE_API_TOKEN=$TOKEN"; echo "CLOUDFLARE_ACCOUNT_ID=$CONTA"; } >> "$GITHUB_ENV"

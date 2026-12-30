#!/bin/sh
# Recette locale du JAR exact archivé, aucun rebuild.
set -eu
PORT="${1:?Usage: scripts/promote-jar.sh PORT}"
case "$PORT" in
    ''|*[!0-9]*) echo 'Port numérique requis' >&2; exit 2 ;;
esac
[ "$PORT" -ge 1024 ] && [ "$PORT" -le 65535 ] || { echo 'Port hors intervalle 1024-65535' >&2; exit 2; }
JAR=target/reservations-1.0.0.jar
CHECKSUM=target/reservations-1.0.0.jar.sha256
test -s "$JAR" && test -s "$CHECKSUM"
sha256sum -c "$CHECKSUM"
mkdir -p preuves/promotion
LOG=preuves/promotion/service.log
BODY=preuves/promotion/health-body.txt
PID=''
cleanup() {
    if [ -n "$PID" ]; then
        kill "$PID" 2>/dev/null || true
        wait "$PID" 2>/dev/null || true
        echo "PROCESSUS_ARRETE=$PID"
    fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
# Refuser si un service HTTP utilise déjà ce port.
if curl -sS --connect-timeout 1 --max-time 2 "http://127.0.0.1:$PORT/health" >/dev/null 2>&1; then
    echo "Port $PORT déjà occupé" >&2
    exit 1
fi
java -jar "$JAR" "$PORT" > "$LOG" 2>&1 &
PID=$!
echo "PROCESSUS_LANCE=$PID"
i=0
while [ "$i" -lt 20 ]; do
    i=$((i+1))
    if ! kill -0 "$PID" 2>/dev/null; then
        cat "$LOG" >&2
        echo 'Le JAR s est arrêté avant la recette' >&2; exit 1
    fi
    status=$(curl -sS --connect-timeout 1 --max-time 2 -o "$BODY" -w '%{http_code}' "http://127.0.0.1:$PORT/health" 2>/dev/null || true)
    echo "TENTATIVE=$i HTTP=$status"
    if [ "$status" = '200' ] && [ "$(cat "$BODY")" = 'ok' ] &&
       grep -Fq "Code 212 : http://127.0.0.1:$PORT" "$LOG" &&
       kill -0 "$PID" 2>/dev/null; then
        printf 'HTTP 200 ; contenu=%s\n' "$(cat "$BODY")" | tee preuves/promotion/resultat.txt
        exit 0
    fi
    sleep 1
done
cat "$LOG" >&2
echo 'Recette /health en échec après 20 tentatives' >&2
exit 1

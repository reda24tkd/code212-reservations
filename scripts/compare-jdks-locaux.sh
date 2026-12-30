#!/bin/bash
# Diagnostic local uniquement : ne remplace pas la preuve Docker Pipeline du TP5.
set -euo pipefail
MODE=${1:?Usage: compare-jdks-locaux.sh SEQUENTIAL|PARALLEL JDK17 JDK21 DOSSIER_PREUVES [SHA]}
J17=${2:?JDK17 requis}; J21=${3:?JDK21 requis}
DEST=${4:?dossier de preuves requis}
SHA=$(git rev-parse "${5:-HEAD}^{commit}")
[[ "$MODE" == SEQUENTIAL || "$MODE" == PARALLEL ]] || { echo "Mode invalide"; exit 2; }
mkdir -p "$DEST"; DEST=$(cd "$DEST" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
for j in 17 21; do mkdir -p "$TMP/jdk$j" "$DEST/jdk$j"; git archive "$SHA" | tar -xf - -C "$TMP/jdk$j"; done
run_jdk() (
  set -e
  local version=$1 home=$2 dir="$DEST/jdk$1"
  cd "$TMP/jdk$version"
  export JAVA_HOME="$home"; export PATH="$home/bin:$PATH"
  printf '%s\n' "$SHA" > "$dir/commit.txt"
  java -version > "$dir/java-version.txt" 2>&1
  mvn -version > "$dir/maven-version.txt" 2>&1
  java -XshowSettings:properties -version 2>&1 | grep -E "java.specification.version = $version\$"
  start=$(date +%s%3N)
  code=0; mvn -o -B clean verify > "$dir/maven.log" 2>&1 || code=$?
  echo "$code" > "$dir/exit-code.txt"
  echo "$(( $(date +%s%3N) - start ))" > "$dir/duree-ms.txt"
  cp target/surefire-reports/TEST-*.xml "$dir/" 2>/dev/null || true
  cp target/site/jacoco/jacoco.xml "$dir/" 2>/dev/null || true
  cp target/reservations-1.0.0.jar "$dir/" 2>/dev/null || true
  echo "JDK $version : code=$code ; durée=$(cat "$dir/duree-ms.txt") ms"
  exit "$code"
)
START=$(date +%s%3N); A=0; B=0
if [[ "$MODE" == PARALLEL ]]; then
  run_jdk 17 "$J17" & pid17=$!
  run_jdk 21 "$J21" & pid21=$!
  wait "$pid17" || A=$?
  wait "$pid21" || B=$?
else
  run_jdk 17 "$J17" || A=$?
  run_jdk 21 "$J21" || B=$?
fi
printf 'MODE=LOCAL_JDKS\nEXECUTION=%s\nSHA=%s\nCACHE=Maven local préchauffé (hors ligne), pas de Docker\nDUREE_TOTALE_MS=%s\nJDK17_EXIT=%s\nJDK21_EXIT=%s\n' "$MODE" "$SHA" "$(( $(date +%s%3N) - START ))" "$A" "$B" | tee "$DEST/comparaison.txt"
[[ "$A" == 0 && "$B" == 0 ]]

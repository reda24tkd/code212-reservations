# Guide de reproduction et relevé des preuves

Énoncé de référence : Énoncés TP Jenkins & CI/CD, six TP, ENSA Marrakech, Walid Bouarifi.

## 0. Dépôt et prérequis

1. Décompressez le kit livré. Pour conserver l'historique, clonez le fichier bundle :
   `git clone projet1-code212.bundle code212-reservations`.
2. Vérifiez `git tag --list`, `git log --oneline --all`, `git status`.
3. Créez un nouveau dépôt GitHub vide réservé au TP ; configurez `git remote set-url origin <URL_GITHUB_DU_BINOME>`.
   Ne forcez jamais le push vers un dépôt où d'autres travaux sont présents.
4. Pour rejouer les TP historiques, poussez dans cet ordre vers main (fast-forward uniquement) :
   `git push origin refs/tags/tp1-01-base:refs/heads/main`, puis le tag suivant.
   Une fois tous les essais passés, poussez `git push origin main --tags`.
   Si vous avez déjà poussé le pipeline final sur main, créez un dépôt de démonstration distinct plutôt que réécrire main.
5. Agent Linux : Git, Java 17+, Maven 3.9+, Docker et curl. Vérifier `java -version`, `mvn -version`,
   `docker version`, `docker info` sous le compte qui exécute l'agent Jenkins.
6. Créez le job `reservations-ci` : Pipeline > Pipeline script from SCM > Git > URL > branche `*/main`
   > script path `Jenkinsfile`. Configurez l'identifiant SCM dans Jenkins si nécessaire.

## TP1 — Trois builds

Pousser, puis lancer Build Now après chaque tag TP1 (ne pas pousser le suivant avant la fin). Consulter Stage View et Console Output.
Le test `creneauxAdjacentsSontAutorises` réserve 9h-10h puis 10h-11h sur la même caméra.
La condition stricte (debut < fin existante) interdit le chevauchement ; une borne égale est valide.
Le remplacement par `!debut.isAfter(autre.fin())` inclut l'égalité et lève une IllegalStateException.
Enregistrer le SHA, build et nom job pour les trois états. Preuve : étapes Checkout/Maven et console rouge/verte.

## TP2 — JUnit et couverture

- Pousser tp2-01-junit, tp2-02-regression, tp2-03-correction : le `post { always { junit ... } }`
  publie les XML même si Maven sort en erreur. Capturer Test Result et Console Output.
- Pousser tp2-04-reference, tp2-05-filtre-sans-tests et tp2-06-filtre-avec-tests.
  Dans Coverage, relever lignes couvertes / total et branches couvertes / total.
  Le rapport XML se trouve dans target/site/jacoco/jacoco.xml après verify.
  La nouvelle méthode listerParMateriel filtre le code du matériel ; deux tests couvrent l'exclusion et l'absence de résultat.
- Reproduire le seuil facultatif avec tp2-07-seuil : 95 d'abord (refus), puis 40 (référence justifiée
  par la couverture globale mesurée, à augmenter au fil des tests HTTP). Le seuil porte sur tout le projet,
  pas uniquement le service métier. Depuis l'ajout des tests HTTP (ApplicationTest), le pipeline final exige 80 % des lignes.
  Pour ne pas bloquer le build TP4 sans test, utilisez 0 pendant ce scénario.
- Démontrer les chiffres du rapport JaCoCo : `python3 scripts/coverage.py chemin/vers/jacoco.xml`.

## TP3 — Multibranch / Pull Request

Après le pipeline final sur main, créer un Multibranch Pipeline `reservations-mb`.
Branch Sources > GitHub > sélectionner un credential autorisé et le dépôt du binôme.
Activer découverte des branches et PR originaires du dépôt ; stratégie HEAD ou merge avec cible explicitée.
Scanner le dépôt. Vérifier main. Le mode manuel est accepté uniquement si le webhook ne joint pas Jenkins.
Pour le webhook utiliser l'URL Jenkins prévue par le labo (GitHub > Settings > Webhooks,
événements push et pull request, endpoint /github-webhook/ et secret configuré côté serveur si requis).
Ne pas exposer un Jenkins local sans configuration de sécurité.

```sh
# main au pipeline final ; créer une PR demo/tp3-regression vers main
git push origin refs/tags/tp3-01-pr-regression:refs/heads/demo/tp3-regression
# Lorsque le build de PR a échoué :
git push origin refs/tags/tp3-02-pr-correction:refs/heads/demo/tp3-regression
```

Ouvrir la PR sur GitHub après le premier push. Après chaque push, vérifier le déclenchement.
Si webhook indisponible : Scan Multibranch Pipeline Now, puis consulter le build PR indexé.
Relever SHA réellement construit (une stratégie merge peut produire un SHA de merge différent du HEAD PR).
Capturer les deux checks de PR, console et journal du scan ou livraison webhook. Si autorisé,
GitHub Settings > Rules/branch protection > demander le check Jenkins avant fusion.
Ne pas déclarer un webhook automatique quand le scan était manuel.

## TP4 — SonarQube et Quality Gate

Utiliser le serveur, profil et projet de TP déclarés par l'encadrant. Installer SonarQube Scanner for Jenkins.
Manage Jenkins > System > SonarQube servers : nom exact, URL accessible depuis l'agent et credential Secret Text.
Sur SonarQube, créer webhook URL Jenkins `/sonarqube-webhook/` (slash final).
Le scanner Maven 5.0.0.4389 est celui du pipeline de départ communiqué ; valider sa compatibilité.
La phase verify génère classes compilées et XML JaCoCo, scanner dans le même workspace.
Sélectionner un profil contenant une condition de couverture du nouveau code applicable.
Lancer tp4-01-sonar comme référence du nouveau code, tp4-02-code-sans-tests (mvn vert mais classe
BilanReservations nouvellement introduite, non couverte), puis tp4-03-code-avec-tests.
Configurer la baseline de nouveau code selon la procédure de l'encadrant avant l'analyse.
Mettre COUVERTURE_MIN=0 pour isoler l'effet du Quality Gate et SONAR_ENABLED=true.
Le webhook fournit le verdict ; timeout de cinq minutes, abortPipeline true bloque la livraison.
Capturer verdict refusé, condition responsable, étape livraison ignorée, puis verdict accepté.
Si le profil contient d'autres conditions, les analyser et corriger ; ne pas supposer qu'une couverture suffit.
La version finale garde le scanner dans le workspace où les classes et le rapport exacts du build JDK17 sont restaurés.

## TP5 — Matrice JDK

Agent Linux étiqueté linux-docker (ou paramètre LINUX_AGENT_LABEL), deux exécuteurs disponibles,
Docker accessible et les deux images Maven versionnées autorisées par l'encadrant.
Vérifier les références : exemples maven:3.9.9-eclipse-temurin-17 et maven:3.9.9-eclipse-temurin-21.
Préchauffer les deux images une fois avant les deux mesures :
`docker pull <image17>; docker pull <image21>`.
Lancer le même SHA (tag tp5-01-matrix ou pipeline final) avec EXECUTION_MODE=SEQUENTIAL,
puis PARALLEL, BUILD_ENV=DOCKER, SONAR_ENABLED=false et PROMOUVOIR=false pour mesurer seulement les tests.
La comparaison utilise MATRIX_DURATION_MS, pas la durée de promotion ou de SonarQube.
Le dépôt Maven .m2-repo est propre dans chaque workspace par JDK : cache dépendances froid à chaque run.
Logs : CACHE_IMAGE_JDK17/21, java-version.txt, maven-version.txt, image.txt, commit.txt.
Vérifier les deux SHA identiques, source release=17 et tests identiques ; rapports JUnit archivés par JDK.
Comparer durée réelle et expliquer nombre de CPU/exécuteurs, téléchargement, caches, concurrence.
La variante LOCAL_JDKS est un diagnostic sans Docker ; son résultat n'est pas une validation Docker Pipeline.

## TP6 — Promotion d'un artefact validé

Multibranch obligatoire, main, PROMOUVOIR=true, SONAR_ENABLED=true si serveur configuré.
Choisir port attribué par le labo. Dans l'étape Archiver le JAR validé relever fingerprint Jenkins,
fichier provenance.txt, SHA-256 et build. Le stash réutilise les sorties du build JDK17 et les transfère.
Lancer main et approuver en moins de 5 minutes ; vérifier la console :
SHA256 OK, lancement, HTTP 200, contenu ok et PROCESSUS_ARRETE. Capturer l'input et les traces.
Relancer une PR, même avec PROMOUVOIR=true : l'input et la recette sont automatiquement ignorés,
car la condition `when { branch 'main'; not { changeRequest() } }` est évaluée avant les steps du stage.
Le message de l'input doit afficher le SHA complet du commit promu.
Relancer main, refuser via Abort ou attendre expiration : la recette ne doit pas démarrer.
Aucun identifiant de cible distante n'est nécessaire pour la recette locale. Si le labo impose
une cible authentifiée, ajouter withCredentials avec l'identifiant Jenkins fourni et ne jamais
afficher/interpoler le secret dans les logs. Ne pas simuler une cible distante.

## Relevé obligatoire (à compléter avec les runs effectivement observés)

Pour chaque scénario : capture avec job, numéro, SHA complet et résultat ; annoter modification,
attendu, observé, interprétation. Conserver les valeurs indiquées par Jenkins, pas un numéro inventé.
Pour TP3, préciser webhook ou indexation manuelle. Pour TP4, préciser la condition réellement refusée.
Pour TP5, fournir les deux rapports JUnit et durée séquentielle/parallèle avec état des caches.
Pour TP6, capturer l'archive, le checksum, l'approbation, HTTP 200 et un refus qui empêche la recette.

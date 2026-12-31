# Code 212 Reservations — Projet 1, Jenkins & CI/CD

Socle Java 17 fourni par M. Walid Bouarifi (ENSA Marrakech), enrichi pour les six TP.
Le service conserve son catalogue de trois matériels et ses règles de réservation en mémoire.
Les routes GET /health, /materiels et /reservations restent locales. Aucun secret n'est versionné.

## Lancer le service

Prérequis Java 17 ou 21, Maven 3.9+, Git.

```sh
mvn -B clean verify
java -jar target/reservations-1.0.0.jar 18082
# autre terminal
curl -fsS http://127.0.0.1:18082/health
curl -fsS http://127.0.0.1:18082/materiels
curl -fsS http://127.0.0.1:18082/reservations
```

La cible de compilation reste `maven.compiler.release=17`, même sous JDK 21.
Les réservations et annulations sont exercées depuis les tests métier. Le service écoute sur 127.0.0.1.

## Structure

- `src/main/java` : socle métier, filtre des réservations et bilan métier.
- `src/test/java` : tests JUnit 5 de réservation, filtre, bilan et routes HTTP.
- `pom.xml` : Maven, Surefire et JaCoCo versionnés.
- `Jenkinsfile` : pipeline cumulatif TP1–TP6, mode Docker par défaut.
- `scripts/promote-jar.sh` : recette HTTP et contrôle du JAR validé.
- `scripts/compare-jdks-locaux.sh` : comparaison locale complémentaire, hors Docker.
- `scripts/coverage.py` : extraction reproductible des compteurs JaCoCo.
- `docs/VALIDATION.md` : procédure détaillée, preuves et points à renseigner.

## Historique des exercices

Les tags permettent de reproduire les cas rouges et verts sans altérer le code final.
Le bundle Git livré préserve les commits, tags et la branche de démonstration TP3.

| TP | Révisions |
|---|---|
| 1 | tp1-01-base → tp1-02-regression → tp1-03-correction |
| 2 | tp2-01-junit → tp2-02-regression → tp2-03-correction → tp2-04-reference → tp2-05-filtre-sans-tests → tp2-06-filtre-avec-tests → tp2-07-seuil |
| 3 | tp3-01-pr-regression → tp3-02-pr-correction (branche de démonstration basée sur le pipeline final) |
| 4 | tp4-01-sonar → tp4-02-code-sans-tests → tp4-03-code-avec-tests |
| 5 | tp5-01-matrix : paramètres SEQUENTIAL / PARALLEL, même SHA |
| 6 | tp6-01-promotion : archivage, stash, approbation, recette |

## Jenkins final

Agent Linux avec Git, Docker CLI/daemon, curl, sha256sum, Java 17+ pour la recette, et 2 exécuteurs pour le parallèle.
Plugins : Pipeline / Declarative, Git, JUnit, Coverage, GitHub Branch Source, Docker Pipeline,
SonarQube Scanner for Jenkins, Pipeline: Input Step et Credentials Binding (si cible authentifiée).
Les stages TP1–4 historiques nécessitent aussi Maven et Java dans le PATH de l'agent.

Le contrôleur peut rester sous Windows et l'agent être sous Linux/WSL.
Ne pas exécuter les agents Docker Linux depuis le nœud Windows natif.
Les images par défaut sont des exemples versionnés : **confirmer les références autorisées par le professeur**.

| Paramètre | Valeur / effet |
|---|---|
| LINUX_AGENT_LABEL | linux-docker ; adapter à votre agent Linux |
| BUILD_ENV | DOCKER pour le TP5 ; LOCAL_JDKS pour un diagnostic local distinct |
| MAVEN_IMAGE_17 et MAVEN_IMAGE_21 | maven:3.9.9-eclipse-temurin-17 et -21 (à valider au labo) |
| EXECUTION_MODE | PARALLEL ou SEQUENTIAL |
| COUVERTURE_MIN | 80 % des lignes globales ; 0 pour mesurer sans seuil. L'essai historique tp2-07-seuil utilisait 95 (refus) puis 40, avant l'ajout des tests HTTP |
| SONAR_ENABLED | true ; false uniquement pour diagnostic, sans verdict SonarQube |
| SONAR_INSTALLATION | SonarQube ; nom exact dans Manage Jenkins |
| SONAR_PROJECT_KEY | code212-reservations ; clé réelle du projet de TP |
| PROMOUVOIR | false par défaut ; true pour TP6, seulement main Multibranch |
| RECETTE_PORT | 18082 ; remplacer par le port du binôme |
| LOCAL_JDK17 / LOCAL_JDK21 | chemins Linux, seulement avec LOCAL_JDKS |

Pour TP6, ne pas confondre le job Pipeline simple `reservations-ci` et le Multibranch.
Le stage d'approbation est ignoré hors branche main, avant l'input. Le message d'approbation affiche le SHA du commit promu.
Le JAR provient du build JDK 17 et est transféré dans le même build par stash/unstash.
La livraison ne recompile jamais. L'empreinte cryptographique SHA-256 est vérifiée avant lancement.

## Ce qui reste à adapter à votre environnement

Les accès GitHub, Jenkins du labo, serveur SonarQube, webhook et images autorisées ne sont pas
présumés disponibles. Les validations observées sont documentées séparément des scénarios à
reproduire. N'utilisez pas une simulation comme preuve d'un service externe réellement exécuté.

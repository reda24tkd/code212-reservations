// TP5–TP6 : Jenkins Multibranch, agent Linux. Les paramètres Docker doivent
// être adaptés aux références versionnées autorisées par l'encadrant.
def checkoutPinned() {
    deleteDir()
    checkout scm
    sh '''
        set -eu
        current="$(git rev-parse HEAD)"
        if [ "$current" != "$SOURCE_SHA" ]; then
            git checkout --detach "$SOURCE_SHA"
        fi
        test "$(git rev-parse HEAD)" = "$SOURCE_SHA"
        printf 'COMMIT=%s JOB=%s BUILD=%s\n' "$SOURCE_SHA" "$JOB_NAME" "$BUILD_NUMBER"
    '''
}

def inEnvironment(String jdk, String image, Closure action) {
    if (params.BUILD_ENV == 'DOCKER') {
        docker.image(image).inside {
            action()
        }
    } else {
        // Variante de diagnostic local, jamais présentée comme un test Docker.
        String home = jdk == '17' ? params.LOCAL_JDK17 : params.LOCAL_JDK21
        if (!home?.trim()) { error "LOCAL_JDK${jdk} non configuré" }
        withEnv(["JAVA_HOME=${home}", "PATH+CODE212_JAVA=${home}/bin"]) {
            action()
        }
    }
}

def runJdk(String jdk, String image) {
    stage("JDK ${jdk}") {
        node(params.LINUX_AGENT_LABEL) {
            // Pas de reuseNode partagé : les deux clean verify ne peuvent pas
            // effacer les classes ou rapports de l'autre branche.
            ws("${env.WORKSPACE}-jdk${jdk}") {
                checkoutPinned()
                String evidenceDir = "preuves/jdk${jdk}"
                withEnv(["JDK_EXPECTED=${jdk}", "JDK_EVIDENCE=${evidenceDir}", "MAVEN_IMAGE=${image}"]) {
                    sh 'mkdir -p "$JDK_EVIDENCE"'
                    if (params.BUILD_ENV == 'DOCKER') {
                        int cached = sh(script: 'docker image inspect "$MAVEN_IMAGE" >/dev/null 2>&1', returnStatus: true)
                        echo "CACHE_IMAGE_JDK${jdk}=${cached == 0 ? 'PRESENTE' : 'ABSENTE'}"
                        if (cached != 0) { docker.image(image).pull() }
                        sh '''docker image inspect "$MAVEN_IMAGE" --format '{{.Id}} {{json .RepoDigests}}' > "$JDK_EVIDENCE/image.txt"'''
                        echo 'CACHE_MAVEN=FROID (workspace nettoyé, dépôt Maven propre par JDK)'
                    } else {
                        echo 'MODE_LOCAL_JDKS : pas de Docker; cache Maven hôte, comparer uniquement à conditions identiques.'
                    }
                    try {
                        inEnvironment(jdk, image) {
                            sh '''
                                set -eu
                                java -version > "$JDK_EVIDENCE/java-version.txt" 2>&1
                                mvn -version > "$JDK_EVIDENCE/maven-version.txt" 2>&1
                                cat "$JDK_EVIDENCE/java-version.txt" "$JDK_EVIDENCE/maven-version.txt"
                                java -XshowSettings:properties -version 2>&1 |
                                    grep -E "java.specification.version = $JDK_EXPECTED\$"
                                printf '%s\n' "$SOURCE_SHA" > "$JDK_EVIDENCE/commit.txt"
                            '''
                            if (params.BUILD_ENV == 'DOCKER') {
                                sh 'mvn -B -Dmaven.repo.local="$WORKSPACE/.m2-repo" clean verify'
                            } else {
                                sh 'mvn -B clean verify'
                            }
                            sh 'test -s target/reservations-1.0.0.jar && test -s target/site/jacoco/jacoco.xml && ls target/surefire-reports/TEST-*.xml'
                        }
                    } finally {
                        // publication même si Maven échoue ; archivage distinct des XML.
                        sh '''
                            mkdir -p "$JDK_EVIDENCE/junit"
                            if [ -d target/surefire-reports ]; then
                                cp target/surefire-reports/TEST-*.xml "$JDK_EVIDENCE/junit/" 2>/dev/null || true
                            fi
                        '''
                        junit testResults: "${evidenceDir}/junit/TEST-*.xml", allowEmptyResults: true
                        archiveArtifacts artifacts: "${evidenceDir}/**", allowEmptyArchive: true
                    }
                    if (jdk == '17') {
                        // Ce sont les sorties du build réellement testé, pas une recompilation.
                        stash name: 'build-jdk17', includes: 'target/classes/**,target/test-classes/**,target/site/jacoco/**,target/reservations-1.0.0.jar'
                    }
                }
            }
        }
    }
}

pipeline {
    agent none

    options {
        skipDefaultCheckout()
        disableConcurrentBuilds()
        skipStagesAfterUnstable()
        timeout(time: 60, unit: 'MINUTES')
    }

    parameters {
        string(name: 'LINUX_AGENT_LABEL', defaultValue: 'linux-docker', description: 'Agent Linux (2 exécuteurs pour le parallèle)')
        choice(name: 'BUILD_ENV', choices: ['DOCKER', 'LOCAL_JDKS'], description: 'DOCKER attendu au TP5 ; LOCAL_JDKS = diagnostic seulement')
        string(name: 'MAVEN_IMAGE_17', defaultValue: 'maven:3.9.9-eclipse-temurin-17', description: 'Image Maven/JDK 17 autorisée et versionnée')
        string(name: 'MAVEN_IMAGE_21', defaultValue: 'maven:3.9.9-eclipse-temurin-21', description: 'Image Maven/JDK 21 autorisée et versionnée')
        string(name: 'LOCAL_JDK17', defaultValue: '', description: 'Chemin JDK 17 sur agent Linux, uniquement diagnostic')
        string(name: 'LOCAL_JDK21', defaultValue: '', description: 'Chemin JDK 21 sur agent Linux, uniquement diagnostic')
        choice(name: 'EXECUTION_MODE', choices: ['PARALLEL', 'SEQUENTIAL'], description: 'Comparer le même SHA avec mêmes caches')
        string(name: 'COUVERTURE_MIN', defaultValue: '80', description: 'Seuil global lignes en % (0 = mesure sans seuil)')
        booleanParam(name: 'SONAR_ENABLED', defaultValue: true, description: 'Analyser avec SonarQube et attendre le Quality Gate')
        string(name: 'SONAR_INSTALLATION', defaultValue: 'SonarQube', description: 'Installation déclarée dans Jenkins')
        string(name: 'SONAR_PROJECT_KEY', defaultValue: 'code212-reservations', description: 'Projet SonarQube du labo')
        booleanParam(name: 'PROMOUVOIR', defaultValue: false, description: 'TP6 : demander une approbation sous main')
        string(name: 'RECETTE_PORT', defaultValue: '18082', description: 'Port local attribué au binôme')
    }

    stages {
        stage('Checkout et traçabilité') {
            agent { label "${params.LINUX_AGENT_LABEL}" }
            steps {
                deleteDir()
                checkout scm
                script {
                    env.SOURCE_SHA = sh(script: 'git rev-parse HEAD', returnStdout: true).trim()
                    echo "JOB=${env.JOB_NAME} BUILD=${env.BUILD_NUMBER} SHA=${env.SOURCE_SHA} BRANCH=${env.BRANCH_NAME ?: 'job simple'}"
                }
            }
        }

        stage('Tests multi-JDK') {
            steps {
                script {
                    long debut = System.currentTimeMillis()
                    try {
                        if (params.EXECUTION_MODE == 'PARALLEL') {
                            parallel(
                                'JDK 17': { runJdk('17', params.MAVEN_IMAGE_17) },
                                'JDK 21': { runJdk('21', params.MAVEN_IMAGE_21) }
                            )
                        } else {
                            runJdk('17', params.MAVEN_IMAGE_17)
                            runJdk('21', params.MAVEN_IMAGE_21)
                        }
                    } finally {
                        echo "MATRIX_MODE=${params.EXECUTION_MODE} MATRIX_DURATION_MS=${System.currentTimeMillis() - debut}"
                    }
                }
            }
        }

        stage('Couverture et analyse') {
            agent { label "${params.LINUX_AGENT_LABEL}" }
            steps {
                script {
                    checkoutPinned()
                    unstash 'build-jdk17'
                    sh 'test -d target/classes && test -s target/site/jacoco/jacoco.xml'
                    double minimum = params.COUVERTURE_MIN.toDouble()
                    if (minimum < 0 || minimum > 100) { error 'Seuil hors intervalle 0-100' }
                    if (minimum > 0) {
                        recordCoverage tools: [[parser: 'JACOCO', pattern: 'target/site/jacoco/jacoco.xml']],
                            failOnError: true,
                            qualityGates: [[threshold: minimum, metric: 'LINE', baseline: 'PROJECT', criticality: 'FAILURE']]
                    } else {
                        recordCoverage tools: [[parser: 'JACOCO', pattern: 'target/site/jacoco/jacoco.xml']], failOnError: true
                    }
                    archiveArtifacts artifacts: 'target/site/jacoco/jacoco.xml', fingerprint: true
                    if (params.SONAR_ENABLED) {
                        withSonarQubeEnv(params.SONAR_INSTALLATION) {
                            withEnv(["TP_SONAR_KEY=${params.SONAR_PROJECT_KEY}"]) {
                                inEnvironment('17', params.MAVEN_IMAGE_17) {
                                    // Dans le conteneur, l'utilisateur Jenkins n'a pas de HOME accessible.
                                    if (params.BUILD_ENV == 'DOCKER') {
                                        env.SONAR_MAVEN_OPTIONS = "-Dmaven.repo.local=${env.WORKSPACE}/.m2-repo -Duser.home=${env.WORKSPACE}"
                                    } else {
                                        env.SONAR_MAVEN_OPTIONS = ''
                                    }
                                    sh 'mvn -B $SONAR_MAVEN_OPTIONS org.sonarsource.scanner.maven:sonar-maven-plugin:5.0.0.4389:sonar -Dsonar.projectKey="$TP_SONAR_KEY" -Dsonar.coverage.jacoco.xmlReportPaths=target/site/jacoco/jacoco.xml'
                                }
                            }
                        }
                    } else {
                        echo 'SONAR_DISABLED : aucune décision SonarQube ne sera revendiquée'
                    }
                }
            }
        }

        stage('Quality Gate') {
            when { expression { params.SONAR_ENABLED } }
            steps {
                timeout(time: 5, unit: 'MINUTES') {
                    waitForQualityGate abortPipeline: true
                }
            }
        }

        stage('Livraison démo') {
            when { expression { params.SONAR_ENABLED } }
            steps {
                echo 'Quality Gate accepté : livraison de démonstration autorisée (aucun déploiement ici)'
            }
        }
        stage('Archiver le JAR validé') {
            agent { label "${params.LINUX_AGENT_LABEL}" }
            steps {
                script {
                    checkoutPinned()
                    unstash 'build-jdk17'
                    sh """
                        set -eu
                        sha256sum target/reservations-1.0.0.jar > target/reservations-1.0.0.jar.sha256
                        cat target/reservations-1.0.0.jar.sha256
                        printf 'SHA=%s JOB=%s BUILD=%s\n' "\$SOURCE_SHA" "\$JOB_NAME" "\$BUILD_NUMBER" > target/provenance.txt
                    """
                    archiveArtifacts artifacts: 'target/reservations-1.0.0.jar,target/reservations-1.0.0.jar.sha256,target/provenance.txt', fingerprint: true
                    stash name: 'jar-valide', includes: 'target/reservations-1.0.0.jar,target/reservations-1.0.0.jar.sha256,target/provenance.txt,scripts/promote-jar.sh'
                }
            }
        }

        stage('Approbation humaine') {
            // La condition est évaluée avant les steps : hors main ou sur une PR,
            // aucune approbation n'est demandée.
            when {
                allOf {
                    branch 'main'
                    not { changeRequest() }
                    expression { params.PROMOUVOIR }
                }
            }
            options { timeout(time: 5, unit: 'MINUTES') }
            steps {
                script {
                    // Step input et non directive input : la directive affichait
                    // « commit null », SOURCE_SHA étant défini pendant le build.
                    def approbateur = input(
                        message: "Promouvoir le JAR validé du commit ${env.SOURCE_SHA} ?",
                        ok: 'Approuver',
                        submitterParameter: 'APPROBATEUR')
                    echo "APPROBATION_ACCORDEE par ${approbateur ?: 'non précisé'} pour ${env.SOURCE_SHA}"
                }
            }
        }

        stage('Recette du JAR archivé') {
            when {
                beforeAgent true
                allOf {
                    branch 'main'
                    not { changeRequest() }
                    expression { params.PROMOUVOIR }
                }
            }
            agent { label "${params.LINUX_AGENT_LABEL}" }
            steps {
                deleteDir()
                unstash 'jar-valide'
                sh 'cat target/provenance.txt'
                sh 'sh scripts/promote-jar.sh "$RECETTE_PORT"'
            }
            post {
                always {
                    archiveArtifacts artifacts: 'preuves/promotion/**', allowEmptyArchive: true
                }
            }
        }
    }
}

pipeline {
    agent any

    options {
        skipDefaultCheckout()
    }

    parameters {
        booleanParam(name: 'SONAR_ENABLED', defaultValue: true,
                     description: 'Activer SonarQube avec le serveur du laboratoire')
        string(name: 'SONAR_INSTALLATION', defaultValue: 'SonarQube', description: 'Nom exact dans Jenkins')
        string(name: 'SONAR_PROJECT_KEY', defaultValue: 'code212-reservations', description: 'Clé SonarQube')
        string(name: 'COUVERTURE_MIN', defaultValue: '40',
               description: 'Seuil de lignes global en %. Essayer 95 pour un refus; 0 désactive le seuil.')
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Vérification Maven') {
            steps {
                sh 'mvn -B clean verify'
            }
            post {
                always {
                    junit testResults: 'target/surefire-reports/TEST-*.xml'
                }
            }
        }
        stage('Couverture du code') {
            steps {
                script {
                    def minimum = params.COUVERTURE_MIN.toDouble()
                    if (minimum < 0 || minimum > 100) { error 'Seuil hors intervalle 0-100' }
                    if (minimum > 0) {
                        recordCoverage tools: [[parser: 'JACOCO', pattern: 'target/site/jacoco/jacoco.xml']],
                            qualityGates: [[threshold: minimum, metric: 'LINE', baseline: 'PROJECT', criticality: 'FAILURE']]
                    } else {
                        recordCoverage tools: [[parser: 'JACOCO', pattern: 'target/site/jacoco/jacoco.xml']]
                    }
                }
            }
        }
        stage('Analyse SonarQube') {
            when { expression { params.SONAR_ENABLED } }
            steps {
                sh 'test -d target/classes && test -s target/site/jacoco/jacoco.xml'
                withSonarQubeEnv(params.SONAR_INSTALLATION) {
                    withEnv(["TP_SONAR_KEY=${params.SONAR_PROJECT_KEY}"]) {
                        sh 'mvn -B org.sonarsource.scanner.maven:sonar-maven-plugin:5.0.0.4389:sonar -Dsonar.projectKey="$TP_SONAR_KEY" -Dsonar.coverage.jacoco.xmlReportPaths=target/site/jacoco/jacoco.xml'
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
                echo 'Livraison de démonstration : Quality Gate accepté'
            }
        }
    }
}

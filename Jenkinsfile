pipeline {
    agent any

    options {
        skipDefaultCheckout()
    }

    parameters {
        booleanParam(name: 'SEUIL_COUVERTURE', defaultValue: false,
                     description: 'Essai TP2 : seuil de lignes de 95 % sur tout le code')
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
                    if (params.SEUIL_COUVERTURE) {
                        recordCoverage tools: [[parser: 'JACOCO', pattern: 'target/site/jacoco/jacoco.xml']],
                            qualityGates: [[threshold: 95.0, metric: 'LINE', baseline: 'PROJECT', criticality: 'FAILURE']]
                    } else {
                        recordCoverage tools: [[parser: 'JACOCO', pattern: 'target/site/jacoco/jacoco.xml']]
                    }
                }
            }
        }
    }
}

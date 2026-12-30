pipeline {
    agent any

    options {
        skipDefaultCheckout()
    }

    parameters {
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
    }
}

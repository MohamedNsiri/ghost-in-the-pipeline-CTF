pipelineJob('finance-app-ci') {
    description('Nexora Finance Application CI Pipeline')

    definition {
        cps {
            sandbox()

            script('''
pipeline {
    agent {
        label 'python'
    }

    options {
        skipDefaultCheckout()
        disableConcurrentBuilds()
    }

    triggers {
        pollSCM('* * * * *')
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()

                git branch: 'main',
                    credentialsId: 'gitea-ci-credentials',
                    url: 'http://gitea:3000/nexora/finance-app.git'
            }
        }

        stage('Unit tests') {
            steps {
                sh '/opt/build-env/bin/python -m pytest tests/ -v --junitxml=test-results.xml'
            }
        }
    }

    post {
        always {
            junit testResults: 'test-results.xml',
                  allowEmptyResults: true
        }
    }
}
            '''.stripIndent())
        }
    }
}

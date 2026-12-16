pipeline {
    agent any

    triggers {
        githubPush()
    }

    options {
        skipDefaultCheckout()
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    environment {
        PROJECT     = 'dotnet/dotnet.csproj'
        PUBLISH_DIR = 'publish'
        ARTIFACT    = 'dotnetapp.tar.gz'
        DOTNET_CLI_TELEMETRY_OPTOUT = '1'
        DOTNET_NOLOGO = '1'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'git log -1 --oneline'
            }
        }

        stage('Restore') {
            steps {
                sh 'dotnet restore ${PROJECT}'
            }
        }

        stage('Build') {
            steps {
                sh 'dotnet build ${PROJECT} -c Release --no-restore'
            }
        }

        stage('Test') {
            steps {
                sh '''
                    TESTS=$(find . -name "*Tests.csproj" -not -path "*/bin/*" -not -path "*/obj/*")
                    if [ -n "$TESTS" ]; then
                        for t in $TESTS; do dotnet test "$t" -c Release; done
                    else
                        echo "No test projects found - skipping tests"
                    fi
                '''
            }
        }

        stage('Publish') {
            steps {
                sh '''
                    rm -rf ${PUBLISH_DIR} ${ARTIFACT}
                    dotnet publish ${PROJECT} -c Release -r linux-x64 --self-contained true \
                        -p:InvariantGlobalization=true -o ${PUBLISH_DIR}
                    tar -czf ${ARTIFACT} -C ${PUBLISH_DIR} .
                    ls -lh ${ARTIFACT}
                '''
                archiveArtifacts artifacts: "${ARTIFACT}", fingerprint: true
            }
        }

        stage('Deploy to Public Server') {
            steps {
                withCredentials([
                    file(credentialsId: 'deploy-env', variable: 'DEPLOY_ENV'),
                    sshUserPrivateKey(credentialsId: 'app-server-ssh',
                                      keyFileVariable: 'SSH_KEY',
                                      usernameVariable: 'SSH_USER')
                ]) {
                    sh 'bash ci/deploy.sh public'
                }
            }
        }

        stage('Deploy to Private Server') {
            steps {
                withCredentials([
                    file(credentialsId: 'deploy-env', variable: 'DEPLOY_ENV'),
                    sshUserPrivateKey(credentialsId: 'app-server-ssh',
                                      keyFileVariable: 'SSH_KEY',
                                      usernameVariable: 'SSH_USER')
                ]) {
                    sh 'bash ci/deploy.sh private'
                }
            }
        }

        stage('Health Check') {
            steps {
                withCredentials([file(credentialsId: 'deploy-env', variable: 'DEPLOY_ENV')]) {
                    sh 'bash ci/health-check.sh'
                }
            }
        }
    }

    post {
        success {
            echo 'Pipeline succeeded - both apps deployed and healthy.'
        }
        failure {
            echo 'Pipeline failed - check the stage logs above.'
        }
        always {
            deleteDir()
        }
    }
}
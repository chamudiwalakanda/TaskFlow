pipeline {
    agent { label 'rootless-docker' }

    environment {
        DOCKERHUB_USER = "chamudiwalakanda"
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm

                script {
                    env.IMAGE_TAG = sh(
                        script: 'git rev-parse --short=7 HEAD',
                        returnStdout: true
                    ).trim()

                    echo "Building images with tag: ${env.IMAGE_TAG}"
                }
            }
        }

        stage('Backend Tests') {
            steps {
                dir('backend') {
                    sh '''
                        npm ci
                        npm test
                    '''
                }
            }
        }

        stage('Frontend Build') {
            steps {
                dir('frontend') {
                    sh '''
                        npm ci
                        npm run build
                    '''
                }
            }
        }

        stage('Build Docker Images') {
            steps {
                sh '''
                    docker build \
                        -t ${DOCKERHUB_USER}/taskflow-backend:${IMAGE_TAG} \
                        ./backend

                    docker build \
                        -t ${DOCKERHUB_USER}/taskflow-frontend:${IMAGE_TAG} \
                        ./frontend

                    docker build \
                        -t ${DOCKERHUB_USER}/taskflow-db:${IMAGE_TAG} \
                        ./database
                '''
            }
        }

        stage('Push Docker Images') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_PASS'
                    )
                ]) {
                    sh '''
                        set +x

                        echo "$DOCKER_PASS" | docker login \
                            -u "$DOCKER_USER" \
                            --password-stdin

                        docker push ${DOCKERHUB_USER}/taskflow-backend:${IMAGE_TAG}
                        docker push ${DOCKERHUB_USER}/taskflow-frontend:${IMAGE_TAG}
                        docker push ${DOCKERHUB_USER}/taskflow-db:${IMAGE_TAG}

                        docker logout
                    '''
                }
            }
        }

        stage('Trigger CD Pipeline') {
            steps {
                build job: 'taskflow-cd',
                    wait: false,
                    parameters: [
                        string(
                            name: 'IMAGE_TAG',
                            value: "${IMAGE_TAG}"
                        )
                    ]
            }
        }
    }

    post {
        always {
            cleanWs()
        }
    }
}

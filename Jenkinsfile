pipeline {
    agent { label 'rootless-docker' }

    environment {
        BACKEND_IMAGE = "taskflow-backend:${BUILD_NUMBER}"
        FRONTEND_IMAGE = "taskflow-frontend:${BUILD_NUMBER}"
        DB_IMAGE = "taskflow-db:${BUILD_NUMBER}"
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build Backend Image') {
            steps {
                dir('backend') {
                    sh "docker build -t ${BACKEND_IMAGE} -t taskflow-backend:latest ."
                }
            }
        }

        stage('Build Frontend Image') {
            steps {
                dir('frontend') {
                    sh "docker build -t ${FRONTEND_IMAGE} -t taskflow-frontend:latest ."
                }
            }
        }

        stage('Build Database Image') {
            steps {
                dir('database') {
                    sh "docker build -t ${DB_IMAGE} -t taskflow-db:latest ."
                }
            }
        }

        stage('Verify Images') {
            steps {
                sh "docker images | grep taskflow"
            }
        }
    }
}

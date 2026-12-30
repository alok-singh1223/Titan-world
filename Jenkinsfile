pipeline {
    agent any

    environment {
        DOCKER_IMAGE = 'aa3000/titan-world'
        IMAGE_TAG = "${env.BUILD_NUMBER}"
    }

    options {
        skipDefaultCheckout(true)
        timestamps()
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build image') {
            steps {
                bat 'docker build --pull -t %DOCKER_IMAGE%:%IMAGE_TAG% .'
                bat 'docker tag %DOCKER_IMAGE%:%IMAGE_TAG% %DOCKER_IMAGE%:latest'
            }
        }

        stage('Push image') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKER_USERNAME',
                        passwordVariable: 'DOCKER_PASSWORD'
                    )
                ]) {
                    bat '''
                        powershell -NoProfile -Command "$env:DOCKER_PASSWORD | docker login --username $env:DOCKER_USERNAME --password-stdin"
                        if errorlevel 1 exit /b 1

                        docker push %DOCKER_IMAGE%:%IMAGE_TAG%
                        if errorlevel 1 exit /b 1

                        docker push %DOCKER_IMAGE%:latest
                        if errorlevel 1 exit /b 1
                    '''
                }
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                withCredentials([
                    file(credentialsId: 'kubeconfig', variable: 'KUBECONFIG'),
                    usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKER_USERNAME',
                        passwordVariable: 'DOCKER_PASSWORD'
                    )
                ]) {
                    bat '''
                        set "KUBECONFIG=%KUBECONFIG%"

                        kubectl apply -f kubernetes/namespace.yaml
                        if errorlevel 1 exit /b 1

                        kubectl create secret docker-registry dockerhub-registry ^
                            --namespace titan ^
                            --docker-server=docker.io ^
                            --docker-username="%DOCKER_USERNAME%" ^
                            --docker-password="%DOCKER_PASSWORD%" ^
                            --dry-run=client -o yaml ^
                            | kubectl apply -f -
                        if errorlevel 1 exit /b 1

                        kubectl apply -f kubernetes/deployment.yaml
                        if errorlevel 1 exit /b 1

                        kubectl apply -f kubernetes/service.yaml
                        if errorlevel 1 exit /b 1

                        kubectl set image deployment/titan-world ^
                            titan-world=%DOCKER_IMAGE%:%IMAGE_TAG% ^
                            --namespace titan
                        if errorlevel 1 exit /b 1

                        kubectl rollout status deployment/titan-world ^
                            --namespace titan ^
                            --timeout=5m
                        if errorlevel 1 exit /b 1
                    '''
                }
            }
        }
    }

    post {
        always {
            bat 'docker logout || exit /b 0'
        }
    }
}

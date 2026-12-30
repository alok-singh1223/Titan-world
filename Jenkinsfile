pipeline {
    agent any

    environment {
        REGISTRY = "docker.io"
        IMAGE = "docker.io/aa3000/titan-world"
        IMAGE_TAG = "${BUILD_NUMBER}"
        NAMESPACE = "titan"
    }

    stages {

        stage("Checkout") {
            steps {
                checkout scm
            }
        }

        stage("Build Docker Image") {
            steps {
                bat '''
                    docker build -t "%IMAGE%:%IMAGE_TAG%" -t "%IMAGE%:latest" .
                '''
            }
        }

        stage("Push Docker Image") {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: "dockerhub-credentials",
                        usernameVariable: "DOCKER_USERNAME",
                        passwordVariable: "DOCKER_PASSWORD"
                    )
                ]) {
                    powershell '''
                        $env:DOCKER_PASSWORD |
                            docker login $env:REGISTRY `
                                --username $env:DOCKER_USERNAME `
                                --password-stdin

                        if ($LASTEXITCODE -ne 0) {
                            throw "Docker login failed"
                        }

                        docker push "$($env:IMAGE):$($env:IMAGE_TAG)"

                        if ($LASTEXITCODE -ne 0) {
                            throw "Docker image push failed"
                        }

                        docker push "$($env:IMAGE):latest"

                        if ($LASTEXITCODE -ne 0) {
                            throw "Docker latest image push failed"
                        }
                    '''
                }
            }
        }

        stage("Deploy to Kubernetes") {
            steps {
                withCredentials([
                    file(
                        credentialsId: "kubernetes-kubeconfig",
                        variable: "KUBECONFIG_FILE"
                    ),
                    usernamePassword(
                        credentialsId: "dockerhub-credentials",
                        usernameVariable: "DOCKER_USERNAME",
                        passwordVariable: "DOCKER_PASSWORD"
                    )
                ]) {
                    bat '''
                        @echo off

                        set "KUBECONFIG=%KUBECONFIG_FILE%"

                        kubectl apply -f kubernetes/namespace.yaml
                        if errorlevel 1 exit /b 1

                        kubectl create secret docker-registry dockerhub-registry ^
                            --namespace "%NAMESPACE%" ^
                            --docker-server="%REGISTRY%" ^
                            --docker-username="%DOCKER_USERNAME%" ^
                            --docker-password="%DOCKER_PASSWORD%" ^
                            --dry-run=client -o yaml > dockerhub-secret.yaml
                        if errorlevel 1 exit /b 1

                        kubectl apply -f dockerhub-secret.yaml
                        if errorlevel 1 exit /b 1

                        del dockerhub-secret.yaml

                        kubectl apply -f kubernetes/deployment.yaml
                        if errorlevel 1 exit /b 1

                        kubectl apply -f kubernetes/service.yaml
                        if errorlevel 1 exit /b 1

                        kubectl apply -f kubernetes/ingress.yaml
                        if errorlevel 1 exit /b 1

                        kubectl set image deployment/titan-world ^
                            titan-world="%IMAGE%:%IMAGE_TAG%" ^
                            --namespace "%NAMESPACE%"
                        if errorlevel 1 exit /b 1

                        kubectl rollout status deployment/titan-world ^
                            --namespace "%NAMESPACE%" ^
                            --timeout=5m
                        if errorlevel 1 exit /b 1
                    '''
                }
            }
        }
    }

    post {
        always {
            bat '''
                docker logout %REGISTRY%
                exit /b 0
            '''
        }
    }
}

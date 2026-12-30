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
                    docker build \
                        -t "$IMAGE:$IMAGE_TAG" \
                        -t "$IMAGE:latest" \
                        .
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
                    bat '''
                        echo "$DOCKER_PASSWORD" |
                            docker login "$REGISTRY" \
                                --username "$DOCKER_USERNAME" \
                                --password-stdin

                        docker push "$IMAGE:$IMAGE_TAG"
                        docker push "$IMAGE:latest"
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
                        export KUBECONFIG="$KUBECONFIG_FILE"

                        kubectl apply -f kubernetes/namespace.yaml

                        kubectl create secret docker-registry dockerhub-registry \
                            --namespace "$NAMESPACE" \
                            --docker-server="$REGISTRY" \
                            --docker-username="$DOCKER_USERNAME" \
                            --docker-password="$DOCKER_PASSWORD" \
                            --dry-run=client -o yaml |
                            kubectl apply -f -

                        kubectl apply -f kubernetes/deployment.yaml
                        kubectl apply -f kubernetes/service.yaml
                        kubectl apply -f kubernetes/ingress.yaml

                        kubectl set image deployment/titan-world \
                            titan-world="$IMAGE:$IMAGE_TAG" \
                            --namespace "$NAMESPACE"

                        kubectl rollout status deployment/titan-world \
                            --namespace "$NAMESPACE" \
                            --timeout=5m
                    '''
                }
            }
        }
    }

    post {
        always {
            bat 'docker logout "$REGISTRY" || true'
        }
    }
}

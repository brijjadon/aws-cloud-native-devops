#!/usr/bin/env bash
set -euo pipefail
: "${AWS_REGION:=ap-south-1}"
: "${EKS_CLUSTER_NAME:=cloud-native-demo-dev}"
aws eks update-kubeconfig --region "$AWS_REGION" --name "$EKS_CLUSTER_NAME"
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/configmap.yaml
echo "Build and push your image to ECR, then replace IMAGE_PLACEHOLDER in k8s/deployment.yaml."

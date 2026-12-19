# Wisecow on Kubernetes

[![CI/CD](https://github.com/nikhilBCA2022/wisecow/actions/workflows/cicd.yaml/badge.svg)](https://github.com/nikhilBCA2022/wisecow/actions/workflows/cicd.yaml)

Wisecow is a small Bash web server that answers every request with a random fortune spoken by an ASCII cow. This repository containerizes it, deploys it to Kubernetes behind a TLS-enabled Ingress, and automates build and deployment with GitHub Actions.

## Architecture

```
Browser --HTTPS--> Ingress (NGINX, terminates TLS) --HTTP--> Service :80 --> Pods :4499 (wisecow)
```

- **Dockerfile**: builds the image (Ubuntu + fortune + cowsay + netcat), runs as a non-root user.
- **Deployment**: 2 replicas with readiness and liveness probes, resource limits, non-root security context.
- **Service** (ClusterIP): stable internal address and load balancing for the pods.
- **Ingress**: routes `wisecow.local` to the Service and serves it over HTTPS using the `wisecow-tls` secret. HTTP is redirected to HTTPS.
- **CI/CD**: GitHub Actions builds and pushes the image, then deploys it and smoke-tests it.

## Repository layout

```
.
├── wisecow.sh                    # the application
├── Dockerfile                    # container image
├── kind-config.yaml              # local/CI Kubernetes cluster (kind) with ports 80/443 mapped
├── k8s/
│   ├── deployment.yaml
│   ├── service.yaml
│   └── ingress.yaml              # TLS configuration
└── .github/workflows/cicd.yaml   # CI/CD pipeline
```

## Run with Docker

```bash
docker build -t wisecow:local .
docker run --rm -p 4499:4499 wisecow:local
curl http://localhost:4499
```

## Deploy to Kubernetes with TLS (kind)

Prerequisites: Docker, kind, kubectl, openssl.

```bash
# 1. Create the cluster
kind create cluster --config kind-config.yaml

# 2. Install the NGINX ingress controller
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.11.2/deploy/static/provider/kind/deploy.yaml
kubectl wait --namespace ingress-nginx --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller --timeout=180s

# 3. Create a self-signed certificate and store it as a TLS secret
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout tls.key -out tls.crt \
  -subj "/CN=wisecow.local/O=wisecow" \
  -addext "subjectAltName=DNS:wisecow.local"
kubectl create secret tls wisecow-tls --cert=tls.crt --key=tls.key

# 4. Deploy the application
kubectl apply -f k8s/

# 5. Test (the image is pulled from Docker Hub)
curl -k --resolve wisecow.local:443:127.0.0.1 https://wisecow.local
```

To open it in a browser, add `127.0.0.1 wisecow.local` to your hosts file and visit `https://wisecow.local` (accept the self-signed certificate warning).

## TLS

TLS is terminated at the Ingress controller. The certificate and key live in the Kubernetes Secret `wisecow-tls`, referenced from `k8s/ingress.yaml`. A plain HTTP request receives a `308` redirect to HTTPS. The certificate here is self-signed for demonstration. In production, cert-manager with Let's Encrypt would issue and renew certificates automatically. The private key is never committed: `tls.key` and `tls.crt` are in `.gitignore`, and the pipeline generates its own certificate at run time.

## CI/CD

On every push to `main` (documentation-only changes are ignored), `.github/workflows/cicd.yaml` runs:

1. **build-and-push**: builds the Docker image and pushes it to Docker Hub as `nikhilj1402/wisecow:latest` and `nikhilj1402/wisecow:sha-<commit>`. The commit tag makes every deployment traceable and easy to roll back.
2. **deploy** (only if the build succeeded): creates a temporary kind cluster, installs the ingress controller, creates a TLS secret, deploys the exact commit-tagged image, waits for the rollout, and smoke-tests the app over HTTPS. The job fails if the cow does not answer.

The same deploy step can target a long-lived cluster (EKS, AKS, GKE) by supplying a kubeconfig as a repository secret instead of creating the temporary cluster.

### Required repository secrets

| Secret | Purpose |
|---|---|
| `DOCKERHUB_USERNAME` | Docker Hub account name |
| `DOCKERHUB_TOKEN` | Docker Hub access token with Read & Write permission |

## Security notes

- The container runs as a non-root user (UID 10001), with privilege escalation disabled.
- No secrets or private keys are stored in the repository. Credentials come from GitHub Actions secrets.
- Images are tagged with the commit SHA so deployments are reproducible.

## Troubleshooting

| Symptom | Check |
|---|---|
| `No fortunes found` | The `fortunes-min` package must be installed in the image |
| `ImagePullBackOff` | The Docker Hub repository must be public and the image name correct |
| `404` from the Ingress | Use the host `wisecow.local` exactly (hosts file or `curl --resolve`) |
| Ports 80/443 busy | Stop the other program, or change the `hostPort` values in `kind-config.yaml` |
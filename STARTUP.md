# Running helloapp locally

This starts a local Kubernetes cluster with [minikube](https://minikube.sigs.k8s.io/),
installs [Argo CD](https://argo-cd.readthedocs.io/) in it, and lets Argo CD deploy
the app from this repository's `k8s/` folder.

## Prerequisites

- Docker (Docker Desktop on macOS), running, with a few GB of memory available
- [minikube](https://minikube.sigs.k8s.io/docs/start/) (tested with 1.39)
- [kubectl](https://kubernetes.io/docs/tasks/tools/) (tested with 1.37)

Both amd64 and arm64 (Apple Silicon) machines work: CI publishes the image for both.

## Start

1. **Start the cluster and Argo CD.** In one terminal, from the repo root:

   ```sh
   ./argocd.sh
   ```

   This starts minikube if needed, installs Argo CD, registers the `helloapp`
   Application, and opens the Argo CD UI. The first run takes a few minutes.
   When it prints the login details, open <https://localhost:8443> (accept the
   self-signed certificate) and sign in as `admin` with the printed password.
   Keep this terminal open; Ctrl-C closes the UI.

2. **Wait for the first sync.** In the UI, `helloapp` should reach
   **Synced** and **Healthy** within about three minutes. You can also check with:

   ```sh
   kubectl get pods -n helloapp
   ```

3. **Open the app.** In a second terminal:

   ```sh
   ./cluster.sh
   ```

   Open the printed URL to see "Hello, World!". Keep this terminal open too;
   on macOS the URL is a tunnel that closes with Ctrl-C.

Both scripts are safe to re-run. After a restart, `./argocd.sh` relaunches the UI
and `./cluster.sh` reopens the app URL.

## How changes get deployed

Every push to `master` runs CI (`.github/workflows/ci.yml`). It builds and tests
the image, pushes it to GHCR, and commits the new image tag to
`k8s/kustomization.yaml`. Argo CD polls the repository and deploys that commit
within about three minutes. Run `git pull` after pushing to pick up CI's commit.

Don't change resources in the `helloapp` namespace with `kubectl`. Argo CD
reverts manual changes; make changes in git instead.

## Using your own fork

The manifests point at this repository and its image. To deploy from a fork,
change `repoURL` in `argocd/application.yaml` to your fork and push. CI's first
run publishes the image under your account and updates the image name in
`k8s/kustomization.yaml` to match. Then make the new GHCR package public
(Package settings → Change visibility) and run `./argocd.sh` again.

## Stop or clean up

```sh
minikube stop     # stop the cluster, keep its state
minikube delete   # remove the cluster entirely
```

## Troubleshooting

- **Port 8443 is in use:** run `PORT=9443 ./argocd.sh`.
- **Pods show `ImagePullBackOff`:** the image isn't pullable. Check that the
  GHCR package is public and that CI's latest run on `master` succeeded.
- **`./cluster.sh` says there's no helloapp Service:** Argo CD hasn't synced
  yet. Check the Application's status in the Argo CD UI.

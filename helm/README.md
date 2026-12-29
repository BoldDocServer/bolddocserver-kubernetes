# Deploy BoldDocServer using Helm

This guide takes you from an empty namespace to a working BoldDocServer that you can open documents with.

Run all commands from the `helm/` folder.

## Before you begin

Collect these items:

| Item | Where to get it |
|---|---|
| License key | [BoldDocServer website](https://www.bolddocserver.com/) (a free trial is available) |
| TLS certificate and private key | Your certificate authority or IT team |
| Public hostname, such as `bolddocserver.example.com` | Your DNS or IT team |
| Spell-check dictionaries (`.dic` and `.aff` files) | [Hunspell dictionaries](https://github.com/wooorm/dictionaries) |
| Redis connection string (only if you turn on collaborative editing) | Your Redis administrator or cloud provider |

You also need:

- A Kubernetes cluster with permission to create namespaces, Secrets, storage claims, workloads, and ingress resources
- [kubectl](https://kubernetes.io/docs/tasks/tools/#kubectl) and [Helm](https://helm.sh/docs/intro/install/)
- A storage class that supports `ReadWriteMany` (RWX)
- Redis and [Metrics Server](https://github.com/kubernetes-sigs/metrics-server), only if you enable collaborative editing or autoscaling respectively

This guide uses `bolddocserver.example.com` as an example hostname. **Replace it with your own hostname** everywhere it appears.

In the commands and files, replace these placeholders with your own values:

| Placeholder | Replace with |
|---|---|
| `<your-license-key>` | Your license key |
| `<your-redis-connection-string>` | Your Redis connection string |
| `<pod-name>` | A name from `kubectl get pods -n bolddocserver` |

> **Windows PowerShell:** type `curl.exe` wherever this guide says `curl`.

## 1. Create the namespace and Secrets

Create a folder named `certs` inside `helm/`. Copy your certificate chain into it as `certificate.crt` and your private key as `private-key.key`. Then run:

```bash
kubectl create namespace bolddocserver
kubectl create secret tls bolddocserver-tls -n bolddocserver --cert=certs/certificate.crt --key=certs/private-key.key
```

Create a file named `secrets.env` with your values, without quotes:

```text
BOLDDOCSERVER_LICENSE=<your-license-key>
REDIS_CACHE_CONNECTION_STRING=<your-redis-connection-string>
```

If you don't use collaborative editing, leave out the Redis line. Create the Secret, then delete the file:

```bash
kubectl create secret generic bolddocserver-secrets -n bolddocserver --from-env-file=secrets.env
rm secrets.env
```

> Never commit `certs/` or `secrets.env` to source control.

## 2. Add the spell-check files

1. Create a folder named `data` inside `helm/` and extract the dictionary package into it. `spellcheck.json` must be directly inside `data/`, not in a subfolder.
2. In `bolddocserver-data-pvc.yaml`, set `storageClassName` if your default storage class doesn't support RWX. To list classes, run `kubectl get storageclass`.
3. Create the storage claim and a temporary helper Pod, copy the files, and check them:

   ```bash
   kubectl apply -f bolddocserver-data-pvc.yaml -f bolddocserver-data-pod.yaml
   kubectl wait --for=condition=Ready pod/bolddocserver-data -n bolddocserver --timeout=120s
   kubectl cp ./data/. bolddocserver-data:/app/data/ -n bolddocserver
   kubectl exec -n bolddocserver bolddocserver-data -- ls -R /app/data
   ```

   You should see `spellcheck.json` and the dictionary files listed. If the helper Pod doesn't become ready, run `kubectl get pvc -n bolddocserver`. The claim should show `Bound`.

4. Delete the helper Pod. The files remain in the storage claim.

   ```bash
   kubectl delete -f bolddocserver-data-pod.yaml
   ```

## 3. Install an ingress controller

Install **one** of the following. Skip this step if it is already installed.

**Traefik**

```bash
helm repo add traefik https://traefik.github.io/charts
helm repo update
helm install traefik traefik/traefik -n traefik --create-namespace
kubectl get svc -n traefik
```

**HAProxy**

```bash
helm repo add haproxytech https://haproxytech.github.io/helm-charts
helm repo update
helm install haproxy-kubernetes-ingress haproxytech/kubernetes-ingress -n haproxy-controller --create-namespace --set controller.service.type=LoadBalancer
kubectl get svc -n haproxy-controller
kubectl get ingressclass
```

The controller is ready when `EXTERNAL-IP` shows an address instead of `<pending>`.

Point your hostname's DNS record to the controller's external IP address or hostname.

## 4. Configure `values.yaml`

In `bolddocserver/values.yaml`, replace `bolddocserver.example.com` with your hostname in:

- All setups: `WOPI_HOST_URL`
- Traefik (default): `traefik.host` and `traefik.serversTransport.serverName`
- HAProxy: `haproxy.host`

For HAProxy, also set `traefik.enabled: false` and `haproxy.enabled: true`. `haproxy.className` must match the name shown by `kubectl get ingressclass`.

Optional settings:

- **Collaborative editing:** set `ENABLE_COLLABORATIVE_EDITING: true`.
- **Autoscaling:** set `autoscaling.enabled: true`. The default range is 1 to 5 Pods.
- **Fixed replicas:** with autoscaling off, set `replicaCount`.

Test collaborative editing with more than one Pod before using it in production.

## 5. Install

```bash
helm install bolddocserver ./bolddocserver -n bolddocserver
```

## 6. Verify

```bash
kubectl rollout status deployment/bolddocserver -n bolddocserver
kubectl get pods -n bolddocserver
curl -i https://bolddocserver.example.com/hosting/discovery
```

You've succeeded when:

- The rollout reports `successfully rolled out`.
- Each BoldDocServer Pod shows `1/1` and `Running`.
- The last command returns `200` and XML containing your hostname. Then [connect SharePoint](https://docs.bolddocserver.com/integrations/sharepoint-integration) or [Nextcloud](https://docs.bolddocserver.com/integrations/nextcloud-integration) and confirm that you can edit and save a document.

## Upgrade

After changing `values.yaml` or the chart, run:

```bash
helm upgrade bolddocserver ./bolddocserver -n bolddocserver
```

To change the license key or Redis connection string, recreate `secrets.env` as in step 1, then run:

```bash
kubectl create secret generic bolddocserver-secrets -n bolddocserver --from-env-file=secrets.env --dry-run=client -o yaml | kubectl apply -f -
rm secrets.env
kubectl rollout restart deployment/bolddocserver -n bolddocserver
```

## Uninstall

To remove the application but keep the Secrets and spell-check files:

```bash
helm uninstall bolddocserver -n bolddocserver
```

To remove everything in the namespace, run `kubectl delete namespace bolddocserver`. **This also deletes the Secrets and storage claim**, and possibly the stored files. Neither command removes the ingress controller.

## Troubleshooting

```bash
kubectl get events -n bolddocserver --sort-by=.metadata.creationTimestamp
kubectl describe pod <pod-name> -n bolddocserver
kubectl logs deployment/bolddocserver -n bolddocserver
kubectl get endpoints bolddocserver-service -n bolddocserver
```

### Common problems

| Problem | What to check |
|---|---|
| Storage claim stays `Pending` | Set `storageClassName` to a class that supports RWX |
| Pod shows `CreateContainerConfigError` | The `bolddocserver-secrets` Secret exists and has the required keys |
| Pod shows `Pending` | The cluster has enough free CPU and memory (see the events) |
| Pod keeps restarting | Read the logs, then check the license key and certificate |
| Hostname doesn't open | DNS points to the ingress controller, and the hostname matches in bolddocserver/values.yaml |
| Certificate warning in the browser | The certificate matches your hostname and includes the full chain |
| Collaborative editing fails | Redis is reachable and the connection string is correct |

Still stuck? Contact the [support portal](https://support.bolddocserver.com/). Remove license keys, passwords, and document content from anything you send.

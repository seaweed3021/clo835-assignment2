# CLO835 Assignment 2 — report

| | |
|---|---|
| Name | Aneeta Jijo |
| Student ID | 123935256 |
| Language chosen | Python |
| Docker Hub image | `aneeta3021/clo835-assignment2` |
| Your repository | https://github.com/seaweed3021/clo835-assignment2 |

## 1. Repository

I copied the contents of the starter's `assignment-2` folder into the root of my own repository, so the workflow is at `.github/workflows/docker.yml`. GitHub only detects workflows in `.github/workflows/` at the repository root. A workflow one folder down, such as `assignment-2/.github/workflows/`, is not run.

```
Aneeta-123935256-LOCAL:~/clo835-assignment2$ git log --oneline
2c58298 (HEAD -> main, origin/main) Release version 0.3
f83f85d Complete Kubernetes deployment and service
545d416 Add Dockerfile and Docker Hub workflow
23d5b74 assignment 2 starter
```

The screenshot below was taken after the first commit. The full history of the four commits is shown in the version 0.3 push screenshot in Section 8.

![git log](screenshots/01-git-log.png)

*Figure 01-git-log: git log*

![GitHub repository with the workflow at the root](screenshots/10-github-repo.png)

## 2. Application: version 0.2

I chose the Python starter. This was the constant in version 0.2:

```python
VERSION = "0.2"
MESSAGE = "Hello world from the CLO835 class!"
```

I ran it with `python -u app.py` and tested it from a second terminal.

```
$ curl http://localhost:8080
Hello world from the CLO835 class!
$ curl -i http://localhost:8080/healthz
HTTP/1.0 200 OK
Server: BaseHTTP/0.6 Python/3.13.4
Date: Tue, 01 Dec 2026 02:36:39 GMT

ok
$ curl -i http://localhost:8080/readyz
HTTP/1.0 200 OK
Server: BaseHTTP/0.6 Python/3.13.4
Date: Tue, 01 Dec 2026 02:36:40 GMT

ok
```

`/healthz` is used for liveness: if the probe keeps failing, Kubernetes restarts the container. `/readyz` is used for readiness: while it fails, the pod receives no Service traffic, but this probe does not restart it. In this starter both paths run the same code; the difference is how Kubernetes uses the results.

![MESSAGE constant and the running app](screenshots/02-app-running.png)

*Figure 02-app-running: MESSAGE constant and the running app*

![Local tests](screenshots/03-curl-tests.png)

*Figure 03-curl-tests: Local tests*

## 3. Dockerfile

```dockerfile
FROM python:3.13-slim
WORKDIR /app
COPY apps/python/app.py .
EXPOSE 8080
CMD ["python", "-u", "app.py"]
```

The base image is `python:3.13-slim`. It is an official image that includes Python, it is smaller than the full image, and my app needs no extra packages. The image targets `linux/amd64` because the EC2 nodes are x86_64.

An `exec format error` means the system cannot execute a file in the format it was given. One cause is running an arm64 image (for example, one built on an Apple Silicon Mac) on an x86_64 node. A script with a missing or invalid `#!` line can also cause it.

```
Aneeta-123935256:~/clo835-assignment2$ docker build --platform linux/amd64 -t aneeta3021/clo835-assignment2:local .
[+] Building 6.3s (9/9) FINISHED
(full output in the docker build screenshot below)
```

```
Aneeta-123935256:~/clo835-assignment2$ docker run -d --name a2test -p 8080:8080 aneeta3021/clo835-assignment2:local
151dc09b1252d1a403317033c27b4a3058ccf1b1b6cfad0518859913b7c57240
Aneeta-123935256:~/clo835-assignment2$ docker ps
CONTAINER ID   IMAGE                                 COMMAND              CREATED        STATUS                  PORTS                                         NAMES
151dc09b1252   aneeta3021/clo835-assignment2:local   "python -u app.py"   1 second ago   Up Less than a second   0.0.0.0:8080->8080/tcp, [::]:8080->8080/tcp   a2test
Aneeta-123935256:~/clo835-assignment2$ curl http://localhost:8080
Hello world from the CLO835 class!
Aneeta-123935256:~/clo835-assignment2$ docker image inspect aneeta3021/clo835-assignment2:local --format '{{.Os}}/{{.Architecture}}'
linux/amd64
```

![Dockerfile](screenshots/04-dockerfile.png)

*Figure 04-dockerfile: Dockerfile*

![docker build](screenshots/05-docker-build.png)

*Figure 05-docker-build: docker build*

![docker run and curl](screenshots/06-docker-run.png)

*Figure 06-docker-run: docker run and curl*

![Image platform](screenshots/07-docker-platform.png)

*Figure 07-docker-platform: Image platform*

## 4. The pipeline

On a push to `main` or `master`, the workflow checks out the code, reads `VERSION` from `app.py`, logs in to Docker Hub, sets up Buildx, then builds the image for `linux/amd64` and pushes it with two tags: the app version and the commit SHA. I created two repository secrets: `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN`.

```yaml
name: Build and Push to Docker Hub

on:
  push:
    branches: [ master, main ]

jobs:
  build-and-push:
    runs-on: ubuntu-latest
    steps:
      - name: Check out the code
        uses: actions/checkout@v7

      - name: Read the app version
        run: echo "APP_VERSION=$(grep -oP '^VERSION = "\K[^"]+' apps/python/app.py)" >> "$GITHUB_ENV"

      - name: Log in to Docker Hub
        uses: docker/login-action@v4
        with:
          username: ${{ secrets.DOCKERHUB_USERNAME }}
          password: ${{ secrets.DOCKERHUB_TOKEN }}

      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v4

      - name: Build and push the image
        uses: docker/build-push-action@v7
        with:
          context: .
          platforms: linux/amd64
          push: true
          tags: |
            ${{ secrets.DOCKERHUB_USERNAME }}/clo835-assignment2:${{ env.APP_VERSION }}
            ${{ secrets.DOCKERHUB_USERNAME }}/clo835-assignment2:${{ github.sha }}
```

The token works like a password for my Docker Hub account. If it were written in the workflow, anyone who could read the repository could use it, and it would stay in the Git history even after being deleted from the file. GitHub stores secrets encrypted and masks them in logs.

A version tag such as `0.2` can be moved to a different image later. The commit SHA tag shows which commit an image was built from, which helps with tracing and debugging. For version 0.2, the tags `0.2` and `545d416b18d4a7673569a635a01c3266e081a3fc` had the same digest (`3797f7216503`).

![Workflow file contents](screenshots/11-workflow-file.png)

*Figure 11-workflow-file: Workflow file contents*

![Repository secret names](screenshots/01-github-secrets.png)

*Figure 01-github-secrets: Repository secret names*

![First successful workflow run](screenshots/08-workflow-v02.png)

*Figure 08-workflow-v02: First successful workflow run*

![Docker Hub tags 0.2 and commit SHA](screenshots/09-dockerhub-v02.png)

*Figure 09-dockerhub-v02: Docker Hub tags 0.2 and commit SHA*

## 5. Kubernetes cluster

I built the three-node kubeadm cluster with the Week 05 Terraform files in AWS Learner Lab.

```
$ terraform init
Initializing the backend...
Initializing provider plugins...
- Finding latest version of hashicorp/aws...
- Installing hashicorp/aws v6.74.0...
- Installed hashicorp/aws v6.74.0 (signed by HashiCorp)
...
Terraform has been successfully initialized!
```

```
$ terraform apply
...
Apply complete! Resources: 16 added, 0 changed, 0 destroyed.

Outputs:

next_step = "ssh -i <your-key.pem> ubuntu@98.92.197.191   # then: kubectl get nodes"
nodeport_url = "http://98.92.197.191:30000/"
private_ips = {
  "master" = "172.31.8.231"
  "worker-1" = "172.31.15.82"
  "worker-2" = "172.31.6.228"
}
public_ips = {
  "master" = "98.92.197.191"
  "worker-1" = "13.220.28.108"
  "worker-2" = "44.201.33.139"
}
```

```
Aneeta-123935256@masternode:~$ kubectl get nodes -o wide
NAME          STATUS   ROLES           AGE     VERSION    INTERNAL-IP    EXTERNAL-IP   OS-IMAGE             KERNEL-VERSION   CONTAINER-RUNTIME
masternode    Ready    control-plane   7m7s    v1.35.11   172.31.8.231   <none>        Ubuntu 26.04.1 LTS   7.0.0-1018-aws   containerd://2.2.2
workernode1   Ready    worker          6m53s   v1.35.11   172.31.15.82   <none>        Ubuntu 26.04.1 LTS   7.0.0-1018-aws   containerd://2.2.2
workernode2   Ready    worker          6m57s   v1.35.11   172.31.6.228   <none>        Ubuntu 26.04.1 LTS   7.0.0-1018-aws   containerd://2.2.2
```

All three nodes are Ready. I ran `kubectl` on the control plane because the assignment requires it, and the cluster setup placed the kubeconfig there (`/home/ubuntu/.kube/config`). It holds the API server address and the credentials `kubectl` uses.

![terraform init](screenshots/12-terraform-init.png)

*Figure 12-terraform-init: terraform init*

![terraform apply](screenshots/13-terraform-apply.png)

*Figure 13-terraform-apply: terraform apply*

![SSH to the control plane](screenshots/14-ssh-control-plane.png)

*Figure 14-ssh-control-plane: SSH to the control plane*

![All nodes Ready](screenshots/15-nodes-ready.png)

*Figure 15-nodes-ready: All nodes Ready*

## 6. Deploy version 0.2

`k8s/deployment.yaml`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: clo835-app
spec:
  replicas: 3
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
  selector:
    matchLabels:
      app: clo835-app
  template:
    metadata:
      labels:
        app: clo835-app
    spec:
      containers:
        - name: web
          image: aneeta3021/clo835-assignment2:0.2
          ports:
            - containerPort: 8080
          readinessProbe:
            httpGet:
              path: /readyz
              port: 8080
          livenessProbe:
            httpGet:
              path: /healthz
              port: 8080
```

`k8s/service.yaml`:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: clo835-service
spec:
  type: NodePort
  selector:
    app: clo835-app
  ports:
    - port: 80
      targetPort: 8080
      nodePort: 30000
```

I copied both files to the control plane with `scp`.

```
Aneeta-123935256@masternode:~$ kubectl apply -f deployment.yaml -f service.yaml
deployment.apps/clo835-app created
service/clo835-service created
Aneeta-123935256@masternode:~$ kubectl rollout status deployment/clo835-app
deployment "clo835-app" successfully rolled out
```

```
Aneeta-123935256@masternode:~$ kubectl get deploy,rs,pods,svc
NAME                         READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/clo835-app   3/3     3            3           2m14s

NAME                                    DESIRED   CURRENT   READY   AGE
replicaset.apps/clo835-app-5fcf47d74d   3         3         3       2m14s

NAME                              READY   STATUS    RESTARTS   AGE
pod/clo835-app-5fcf47d74d-fhp7m   1/1     Running   0          2m14s
pod/clo835-app-5fcf47d74d-kmmsd   1/1     Running   0          2m14s
pod/clo835-app-5fcf47d74d-lm8kn   1/1     Running   0          2m14s

NAME                     TYPE        CLUSTER-IP    EXTERNAL-IP   PORT(S)        AGE
service/clo835-service   NodePort    10.104.7.31   <none>        80:30000/TCP   2m14s
service/kubernetes       ClusterIP   10.96.0.1     <none>        443/TCP        20m
Aneeta-123935256@masternode:~$ kubectl get pods -o wide
NAME                          READY   STATUS    RESTARTS   AGE     IP           NODE          NOMINATED NODE   READINESS GATES
clo835-app-5fcf47d74d-fhp7m   1/1     Running   0          2m56s   10.244.2.3   workernode1   <none>           <none>
clo835-app-5fcf47d74d-kmmsd   1/1     Running   0          2m56s   10.244.2.2   workernode1   <none>           <none>
clo835-app-5fcf47d74d-lm8kn   1/1     Running   0          2m56s   10.244.1.4   workernode2   <none>           <none>
```

Two pods ran on `workernode1` (`fhp7m`, `kmmsd`), one on `workernode2` (`lm8kn`), and none on `masternode`. The Service finds pods by label. If its selector did not match the pod template labels (`app: clo835-app`), it would have no endpoints to send traffic to.

![Manifests](screenshots/16-manifests.png)

*Figure 16-manifests: Manifests*

![service.yaml](screenshots/16b-service-yaml.png)

*Figure 16b-service-yaml: service.yaml*

![Apply and rollout](screenshots/17-deploy-apply.png)

*Figure 17-deploy-apply: Apply and rollout*

![Resources](screenshots/18-get-all.png)

*Figure 18-get-all: Resources*

![Pod placement](screenshots/19-pods-wide.png)

*Figure 19-pods-wide: Pod placement*

## 7. Access through all three nodes

```
Aneeta-123935256@masternode:~$ curl http://localhost:30000
Hello world from the CLO835 class!
```

A NodePort Service opens port 30000 on every node. The networking rules set up by `kube-proxy` forward a request to a ready pod, even on another node, and Flannel carries the traffic between nodes. So `masternode` served the app without running an app pod. The Week 05 Terraform rules `master_nodeport` and `worker_nodeport` already allow TCP 30000-32767, so I made no security group changes.

![curl on the control plane](screenshots/20-curl-nodeport.png)

![0.2 on master, http://98.92.197.191:30000](screenshots/21-v02-master.png)

*Figure 21-v02-master: 0.2 on master, http://98.92.197.191:30000*

![0.2 on worker 1, http://13.220.28.108:30000](screenshots/22-v02-worker1.png)

*Figure 22-v02-worker1: 0.2 on worker 1, http://13.220.28.108:30000*

![0.2 on worker 2, http://44.201.33.139:30000](screenshots/23-v02-worker2.png)

*Figure 23-v02-worker2: 0.2 on worker 2, http://44.201.33.139:30000*

## 8. The rollout: version 0.3

I changed both constants, committed and pushed:

```python
VERSION = "0.3"
MESSAGE = "Hello world from the CLO835 class and 123935256!"
```

![Version 0.3 constants](screenshots/24-message-v03.png)

*Figure 24-message-v03: Version 0.3 constants*

![Commit and push](screenshots/25-push-v03.png)

*Figure 25-push-v03: Commit and push*

![Second successful workflow run](screenshots/26-workflow-v03.png)

*Figure 26-workflow-v03: Second successful workflow run*

![Docker Hub tag 0.3](screenshots/27-dockerhub-v03.png)

*Figure 27-dockerhub-v03: Docker Hub tag 0.3*

![ReplicaSet before the update](screenshots/28-rs-before-update.png)

*Figure 28-rs-before-update: ReplicaSet before the update*

```
Aneeta-123935256@masternode:~$ kubectl annotate deployment/clo835-app kubernetes.io/change-cause="Version 0.2" --overwrite
Aneeta-123935256@masternode:~$ kubectl set image deployment/clo835-app web=aneeta3021/clo835-assignment2:0.3
Aneeta-123935256@masternode:~$ kubectl annotate deployment/clo835-app kubernetes.io/change-cause="Version 0.3" --overwrite
Aneeta-123935256@masternode:~$ kubectl rollout status deployment/clo835-app
Waiting for deployment "clo835-app" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "clo835-app" rollout to finish: 1 old replicas are pending termination...
deployment "clo835-app" successfully rolled out
```

```
Aneeta-123935256@masternode:~$ kubectl get rs
NAME                    DESIRED   CURRENT   READY   AGE
clo835-app-5fcf47d74d   0         0         0       18m
clo835-app-975698477    3         3         3       49s
Aneeta-123935256@masternode:~$ kubectl get pods -o wide
NAME                         READY   STATUS    RESTARTS   AGE   IP           NODE          NOMINATED NODE   READINESS GATES
clo835-app-975698477-4zdl5   1/1     Running   0          47s   10.244.1.5   workernode2   <none>           <none>
clo835-app-975698477-bk4p5   1/1     Running   0          36s   10.244.2.5   workernode1   <none>           <none>
clo835-app-975698477-fgnjl   1/1     Running   0          49s   10.244.2.4   workernode1   <none>           <none>
Aneeta-123935256@masternode:~$ kubectl rollout history deployment/clo835-app
deployment.apps/clo835-app
REVISION  CHANGE-CAUSE
1         Version 0.2
2         Version 0.3

Aneeta-123935256@masternode:~$ curl http://localhost:30000
Hello world from the CLO835 class and 123935256!
```

The old ReplicaSet (`5fcf47d74d`) held 0 pods and the new one (`975698477`) held 3. A rolling update scales the new ReplicaSet up gradually while scaling the old one down. `maxSurge: 1` allows one extra pod, and `maxUnavailable: 0` keeps three pods available. The readiness probe keeps a new pod out of Service traffic until it is ready.

![Rolling update](screenshots/29-rollout-v03.png)

*Figure 29-rollout-v03: Rolling update*

![Version 0.3 results](screenshots/30-v03-results.png)

*Figure 30-v03-results: Version 0.3 results*

![Version 0.3 in the browser](screenshots/31-browser-v03.png)

*Figure 31-browser-v03: Version 0.3 in the browser*

## 9. The rollback

The first part of the rollback screenshot below shows the history and ReplicaSets before the rollback.

```
Aneeta-123935256@masternode:~$ kubectl rollout history deployment/clo835-app
deployment.apps/clo835-app
REVISION  CHANGE-CAUSE
1         Version 0.2
2         Version 0.3

Aneeta-123935256@masternode:~$ kubectl get rs
NAME                    DESIRED   CURRENT   READY   AGE
clo835-app-5fcf47d74d   0         0         0       21m
clo835-app-975698477    3         3         3       3m7s
```

```
Aneeta-123935256@masternode:~$ kubectl rollout undo deployment/clo835-app
deployment.apps/clo835-app rolled back
Aneeta-123935256@masternode:~$ kubectl rollout status deployment/clo835-app
Waiting for deployment "clo835-app" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "clo835-app" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "clo835-app" rollout to finish: 1 old replicas are pending termination...
deployment "clo835-app" successfully rolled out
Aneeta-123935256@masternode:~$ kubectl get rs
NAME                    DESIRED   CURRENT   READY   AGE
clo835-app-5fcf47d74d   3         3         3       23m
clo835-app-975698477    0         0         0       5m19s
Aneeta-123935256@masternode:~$ kubectl get pods -o wide
NAME                          READY   STATUS    RESTARTS   AGE    IP           NODE          NOMINATED NODE   READINESS GATES
clo835-app-5fcf47d74d-fdlcm   1/1     Running   0          118s   10.244.1.6   workernode2   <none>           <none>
clo835-app-5fcf47d74d-gfdrb   1/1     Running   0          119s   10.244.2.6   workernode1   <none>           <none>
clo835-app-5fcf47d74d-rd4fw   1/1     Running   0          117s   10.244.2.7   workernode1   <none>           <none>
Aneeta-123935256@masternode:~$ kubectl rollout history deployment/clo835-app
deployment.apps/clo835-app
REVISION  CHANGE-CAUSE
2         Version 0.3
3         Version 0.2

Aneeta-123935256@masternode:~$ curl http://localhost:30000
Hello world from the CLO835 class!
```

Before the rollback, `clo835-app-975698477` held the 3 pods. Afterwards, `clo835-app-5fcf47d74d` held 3 and `975698477` held 0. The pods have new names because the old ReplicaSet created new ones. Revision 1 became revision 3. No new build was needed: the rollback restored the earlier pod template, which uses the `0.2` image already on Docker Hub.

![History before the rollback, then rollback and status](screenshots/32-33-rollback.png)

*Figure 32-33-rollback: History before the rollback, then rollback and status*

![After the rollback](screenshots/34-after-rollback.png)

*Figure 34-after-rollback: After the rollback*

![Browser back on 0.2](screenshots/35-browser-rollback.png)

*Figure 35-browser-rollback: Browser back on 0.2*

## 10. The problems that I met

1. **Wrong folder path.** `cp` failed with "No such file or directory", so there was nothing to commit and `.github/workflows` was missing. I had typed the folder name with hyphens (`clo835-fall-2026`), but it uses underscores (`clo835_fall_2026`). I reran `cp` with the correct path, confirmed the files with `ls -a`, and committed them.
2. **Local commands run on the server.** While creating the manifests in my SSH window, I got "No such file or directory" because the project folder only exists on my computer. I opened a local Git Bash window, created the files there, and copied them to the control plane with `scp`.
3. **`kubectl` run on my computer.** During the 0.3 update, `kubectl` failed to connect to `localhost:8080`, and `curl` failed on port 30000, because I was in my local window. Nothing changed on the cluster. I switched to the SSH window (`@masternode`) and ran the commands again. Different prompt labels helped me tell the windows apart.

## 11. Cleanup

```
Aneeta-123935256@masternode:~$ kubectl delete -f deployment.yaml -f service.yaml
kubectl get deploy,rs,pods,svc
deployment.apps "clo835-app" deleted from default namespace
service "clo835-service" deleted from default namespace
NAME                              READY   STATUS        RESTARTS   AGE
pod/clo835-app-5fcf47d74d-fdlcm   1/1     Terminating   0          7m25s
pod/clo835-app-5fcf47d74d-gfdrb   1/1     Terminating   0          7m26s
pod/clo835-app-5fcf47d74d-rd4fw   1/1     Terminating   0          7m24s

NAME                 TYPE        CLUSTER-IP   EXTERNAL-IP   PORT(S)   AGE
service/kubernetes   ClusterIP   10.96.0.1    <none>        443/TCP   47m

```

```
$ terraform destroy
...
aws_instance.master: Destruction complete after 30s
aws_security_group.master: Destroying... [id=sg-0811f82046ab77f9b]
aws_security_group.master: Destruction complete after 1s

Destroy complete! Resources: 16 destroyed.
```

Stopping an EC2 instance ends its compute charges, but other resources can still cost money, such as attached EBS volumes, snapshots and allocated Elastic IPs. `terraform destroy` removes the resources Terraform created and tracks.

![Kubernetes resources deleted](screenshots/36-kubectl-delete.png)

![Destroy complete](screenshots/37-terraform-destroy.png)

*Figure 37-terraform-destroy: Destroy complete*

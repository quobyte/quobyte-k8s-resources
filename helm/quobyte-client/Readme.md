## Quobyte-client Helm Chart

This Helm chart installs the Quobyte client 
as a `daemonset` to your worker nodes. 
This will allow to mount Quobyte volumes 
and consume persistent storage from containers.

This Helm Chart can be installed as usual:

``` 
helm install my-storage-client oci://quay.io/quobyte/charts/quobyte-client --version <version> [overrides]
``` 

To see all available chart values for the Quobyte client Helm chart:
``` 
helm show values oci://quay.io/quobyte/charts/quobyte-client
``` 

## Customizing labels, annotations and the pod spec

| Value | Purpose |
|---|---|
| `commonLabels` / `commonAnnotations` | Added to every rendered resource (and the pods) |
| `daemonset.labels` / `daemonset.annotations` | Only on the DaemonSet object |
| `podLabels` / `podAnnotations` | Only on the client pods |
| `image.repository` / `image.tag` / `image.digest` / `image.pullPolicy` | Client image (tag defaults to `appVersion`). `quobyte.clientImage` still works and overrides these |
| `daemonset.updateStrategy` | e.g. `{type: OnDelete}`. A rolling update restarts the FUSE mount on every node |
| `priorityClassName` | `system-node-critical` is recommended for a node storage agent |
| `quobyte.hostnameSuffix` | Announce the client as `<node><suffix>`, falling back to the host IP if it does not resolve |
| `quobyte.httpPort` / `quobyte.httpBindPodIP` / `quobyte.memlockLimit` / `quobyte.logLevel` | Client runtime options |
| `extraEnv` / `extraEnvFrom` / `extraVolumes` / `extraVolumeMounts` / `extraInitContainers` | Extend the pod spec |
| `securityContext` / `podSecurityContext` / `startupProbe` / `readinessProbe` / `livenessProbe` | Override the defaults |
| `metrics.prometheusAnnotations` / `metrics.podMonitor.*` | Prometheus scrape annotations and an optional prometheus-operator `PodMonitor` |

All resources carry the recommended `app.kubernetes.io/*` labels. The DaemonSet
selector stays `role: client` and the name stays `quobyte-client-ds`, because
selectors are immutable and a renamed DaemonSet would compete for the same
hostPort and mount point.

See [`ci/full-values.yaml`](ci/full-values.yaml) for an example that uses most options.

## Development

Templates are formatted with [helmfmt](https://github.com/digitalstudium/helmfmt)
(`helmfmt helm/quobyte-client`, or via `pre-commit install`). CI runs `helm lint`,
`helmfmt --check` and [kube-score](https://github.com/zegl/kube-score) on the
rendered chart.

## Restrict client pods to a single NUMA node

1. Enable following feature gates in the kubelet configuration on all the k8s hosts

    ```bash
    - "topology-manager-policy=single-numa-node" # single-numa-node/best-effort
    - "cpu-manager-policy=static" # Requires static allocation
    - "kube-reserved=cpu=500m,memory=512Mi" # Adjust as required
    - "system-reserved=cpu=500m,memory=512Mi" # Adjust as required
    ```

    Remove /var/lib/kubelet/cpu_manager_state and restart kubelet service.

    Verify that the configuration is effective using `cat  /var/lib/kubelet/cpu_manager_state`. The
    output should look like the follwoing with `"policyName":"static"`

    ```bash
    {"policyName":"static","defaultCpuSet":"1-16","checksum":...}
    ```

2. Install scheduler plugin with the name `topology-aware-scheduler`

    ```bash
    helm install scheduler-plugins scheduler-plugins \
        --repo https://scheduler-plugins.sigs.k8s.io \
        --create-namespace \ 
        --namespace scheduler-plugins \ 
        --set scheduler.name="topology-aware-scheduler" \ 
        --set controller.enabled=true
    ```

3. Install `quobyte/quobyte-client` chart with `schedulerName: topology-aware-scheduler` and with
   matching resource requests and limits.

4. Verify the NUMA node assignment to the quobyte-client pods using the command 
  `cat /var/lib/kubelet/cpu_manager_state | grep quobyte-client` on k8s nodes. CPUs from a single
  node must be allocated to the quobyte-client pod.

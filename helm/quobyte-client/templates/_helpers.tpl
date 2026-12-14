{{/*
Chart name, truncated to the 63 character DNS label limit.
*/}}
{{- define "quobyte-client.name" -}}
  {{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Name of the DaemonSet. Defaults to "quobyte-client-ds" to stay upgrade
compatible with chart versions < 0.4.0 (renaming would create a second
DaemonSet that competes for the same hostPort and mount point).
*/}}
{{- define "quobyte-client.fullname" -}}
  {{- default "quobyte-client-ds" .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Chart name and version, as used by the helm.sh/chart label.
*/}}
{{- define "quobyte-client.chart" -}}
  {{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Selector labels. These are immutable on an existing DaemonSet, so they keep
the legacy "role: client" label. Do not change them.
*/}}
{{- define "quobyte-client.selectorLabels" -}}
role: client
{{- end }}

{{/*
Recommended labels, plus .Values.commonLabels.
*/}}
{{- define "quobyte-client.labels" -}}
helm.sh/chart: {{ include "quobyte-client.chart" . }}
app.kubernetes.io/name: {{ include "quobyte-client.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ include "quobyte-client.imageTag" . | trunc 63 | quote }}
app.kubernetes.io/component: client
app.kubernetes.io/part-of: quobyte
app.kubernetes.io/managed-by: {{ .Release.Service }}
  {{- with .Values.commonLabels }}
{{ toYaml . }}
  {{- end }}
{{- end }}

{{/*
Image tag: image.tag, falling back to the chart appVersion.
*/}}
{{- define "quobyte-client.imageTag" -}}
  {{- default .Chart.AppVersion .Values.image.tag }}
{{- end }}

{{/*
Full image reference. The legacy quobyte.clientImage wins when it is set.
*/}}
{{- define "quobyte-client.image" -}}
  {{- if .Values.quobyte.clientImage }}
    {{- .Values.quobyte.clientImage }}
  {{- else if .Values.image.digest }}
    {{- printf "%s@%s" .Values.image.repository .Values.image.digest }}
  {{- else }}
    {{- printf "%s:%s" .Values.image.repository (include "quobyte-client.imageTag" .) }}
  {{- end }}
{{- end }}

{{/*
Image pull policy. The legacy quobyte.clientImagePullPolicy wins when it is set.
*/}}
{{- define "quobyte-client.imagePullPolicy" -}}
  {{- default .Values.image.pullPolicy .Values.quobyte.clientImagePullPolicy }}
{{- end }}

{{/*
Name of the ServiceAccount to use.
*/}}
{{- define "quobyte-client.serviceAccountName" -}}
  {{- if .Values.serviceAccount.create }}
    {{- default (include "quobyte-client.name" .) .Values.serviceAccount.name }}
  {{- else }}
    {{- default "default" .Values.serviceAccount.name }}
  {{- end }}
{{- end }}

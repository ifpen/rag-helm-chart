{{/*
Expand the name of the chart.
*/}}
{{- define "fastit-rag.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "fastit-rag.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "fastit-rag.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "fastit-rag.labels" -}}
helm.sh/chart: {{ include "fastit-rag.chart" . }}
{{ include "fastit-rag.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "fastit-rag.selectorLabels" -}}
app.kubernetes.io/name: {{ include "fastit-rag.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "fastit-rag.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "fastit-rag.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}



{{- define "fastit-rag.configmapName" -}}
{{- printf "%s-env" (include "fastit-rag.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "fastit-rag.secretName" -}}
{{- printf "%s-env" (include "fastit-rag.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}


{{/*
  Some helper functions to differentiate the selectorlabels depending on the component
  To use those, you first need to init the component value like so at the begining of the manifest:
    {{- $component := dict "root" . "component" "worker" -}}
*/}}
{{/* Selector shared by a component's Deployment and any Service targeting it. */}}
{{- define "fastit-rag.componentSelectorLabels" -}}
{{ include "fastit-rag.selectorLabels" .root }}
app.kubernetes.io/component: {{ .component | quote }}
{{- end }}

{{/* Full labels for the Deployment and its Pods. */}}
{{- define "fastit-rag.componentLabels" -}}
{{ include "fastit-rag.labels" .root }}
app.kubernetes.io/component: {{ .component | quote }}
{{- end }}





{{/*
  *****************************************************************************
  Container Environments
  *****************************************************************************
*/}}
{{- define "fastit-rag.envFrom" -}}
{{- $config := .Values.env.config -}}
{{- $secret := .Values.env.secret -}}
{{- if $config.createConfigMap }}
- configMapRef:
    name: {{ include "fastit-rag.configmapName" . | quote }}
{{- end }}
{{- if $secret.createSecret }}
- secretRef:
    name: {{ include "fastit-rag.secretName" . | quote }}
{{- end }}
{{- with $config.existingConfigMap }}
- configMapRef:
    name: {{ . | quote }}
{{- end }}
{{- with $secret.existingSecret }}
- secretRef:
    name: {{ . | quote }}
{{- end }}
{{- end }}


{{- define "fastit-rag.configData" -}}
{{- $data := dict "NAMESPACE" .Release.Namespace -}}

{{- if .Values.postgres.enabled -}}
{{- $pg := .Subcharts.postgres -}}
{{- $clusterName := include "svc-postgres.clusterName" $pg -}}
{{- $_ := set $data "POSTGRES_IP" (printf "%s-rw" $clusterName) -}}
{{- $_ := set $data "POSTGRES_NAME" $pg.Values.database.name -}}
{{- $_ := set $data "POSTGRES_PORT" "5432" -}}
{{- $_ := set $data "POSTGRES_STORAGE_SIZE" $pg.Values.cluster.storage.size -}}
{{- end -}}

{{- if .Values.redis.enabled -}}
{{- $_ := set $data "CELERY_BROKER_URL" "redis://redis:6379/0" -}}
{{- $_ := set $data "CELERY_RESULT_BACKEND" "redis://redis:6379/1" -}}
{{- end -}}

{{- $data = mergeOverwrite $data (.Values.env.config.values | default dict) -}}
{{- range $key, $value := $data }}
{{ $key }}: {{ $value | toString | quote }}
{{- end -}}
{{- end -}}

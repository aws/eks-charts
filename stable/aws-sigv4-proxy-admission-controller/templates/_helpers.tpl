{{/*
Expand the name of the chart.
*/}}
{{- define "aws-sigv4-proxy-admission-controller.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "aws-sigv4-proxy-admission-controller.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "aws-sigv4-proxy-admission-controller.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "aws-sigv4-proxy-admission-controller.labels" -}}
helm.sh/chart: {{ include "aws-sigv4-proxy-admission-controller.chart" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "aws-sigv4-proxy-admission-controller.serviceAccountName" -}}
  {{ default (include "aws-sigv4-proxy-admission-controller.fullname" .) .Values.serviceAccount.name }}
{{- end -}}

{{/*
Certificates for webhook. The controller reads its certificate only when it starts, so an upgrade must keep the
existing one. A new CA would make the API server reject the running pod.
*/}}
{{- define "aws-sigv4-proxy-admission-controller.gen-certs" -}}
{{- $fullName := ( include "aws-sigv4-proxy-admission-controller.fullname" . ) -}}
{{- $secret := lookup "v1" "Secret" .Release.Namespace ( printf "%s-webhook-certs" $fullName ) | default dict -}}
{{- $webhookConfig := lookup "admissionregistration.k8s.io/v1" "MutatingWebhookConfiguration" "" ( printf "%s-webhook-config" $fullName ) | default dict -}}
{{- $webhook := first ( $webhookConfig.webhooks | default ( list dict ) ) -}}
{{- $caCert := dig "clientConfig" "caBundle" "" $webhook -}}
{{- $clientCert := dig "data" "cert.pem" "" $secret -}}
{{- $clientKey := dig "data" "key.pem" "" $secret -}}
{{- if and $caCert $clientCert $clientKey -}}
caCert: {{ $caCert }}
clientCert: {{ $clientCert }}
clientKey: {{ $clientKey }}
{{- else -}}
{{- $serviceName := ( printf "%s-%s" $fullName "webhook-service" ) -}}
{{- $altNames := list ( printf "%s.%s" $serviceName .Release.Namespace ) ( printf "%s.%s.svc" $serviceName .Release.Namespace ) -}}
{{- $ca := genCA "aws-sigv4-proxy-admission-controller-ca" 3650 -}}
{{- $cert := genSignedCert $fullName nil $altNames 3650 $ca -}}
caCert: {{ $ca.Cert | b64enc }}
clientCert: {{ $cert.Cert | b64enc }}
clientKey: {{ $cert.Key | b64enc }}
{{- end -}}
{{- end -}}

{{- define "bolddocserver.name" -}}
{{- .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "bolddocserver.fullname" -}}
{{- include "bolddocserver.name" . -}}
{{- end -}}

{{- define "bolddocserver.labels" -}}
app.kubernetes.io/name: {{ include "bolddocserver.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version | replace "+" "_" }}
{{- end -}}

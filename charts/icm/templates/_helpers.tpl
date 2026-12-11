{{- define "icm.labels" -}}
app.kubernetes.io/name: icm-backend
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: icm
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version | replace "+" "_" }}
{{- end -}}

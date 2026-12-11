{{- define "citizen360.name" -}}
{{- .Chart.Name -}}
{{- end -}}

{{- define "citizen360.labels" -}}
app.kubernetes.io/name: citizen360
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version | replace "+" "_" }}
{{- end -}}

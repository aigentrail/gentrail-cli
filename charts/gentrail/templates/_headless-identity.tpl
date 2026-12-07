{{- define "gentrail.headlessMaterial" -}}
{{- if not (hasKey .Values "_headlessMaterial") -}}
{{- $server := lookup "v1" "Secret" .Release.Namespace "headless-server" -}}
{{- $dashboard := lookup "v1" "Secret" .Release.Namespace "headless-dashboard" -}}
{{- $revision := .Values.headless.credentialRevision | toString -}}
{{- $material := dict -}}
{{- if and $server $dashboard (eq (index ($server.metadata.annotations | default dict) "gentrail.ai/credential-revision") $revision) (eq (index ($dashboard.metadata.annotations | default dict) "gentrail.ai/credential-revision") $revision) -}}
{{- if ne (index $server.data "ca.crt") (index $dashboard.data "ca.crt") -}}
{{- fail "headless service identity CA mismatch; increment headless.credentialRevision to rotate" -}}
{{- end -}}
{{- $_ := set $material "ca.crt" (index $server.data "ca.crt" | b64dec) -}}
{{- range $role, $secret := dict "server" $server "dashboard" $dashboard -}}
{{- $_ := set $material (printf "%s.crt" $role) (index $secret.data "tls.crt" | b64dec) -}}
{{- $_ := set $material (printf "%s.key" $role) (index $secret.data "tls.key" | b64dec) -}}
{{- end -}}
{{- else -}}
{{- $authority := genCA "gentrail-headless" 3650 -}}
{{- $names := list "headless" (printf "headless.%s" .Release.Namespace) (printf "headless.%s.svc" .Release.Namespace) (printf "headless.%s.svc.cluster.local" .Release.Namespace) -}}
{{- $serverCertificate := genSignedCert "headless" nil $names 365 $authority -}}
{{- $clientCertificate := genSignedCert "dashboard" nil (list "dashboard") 365 $authority -}}
{{- $_ := set $material "ca.crt" $authority.Cert -}}
{{- $_ := set $material "server.crt" $serverCertificate.Cert -}}
{{- $_ := set $material "server.key" $serverCertificate.Key -}}
{{- $_ := set $material "dashboard.crt" $clientCertificate.Cert -}}
{{- $_ := set $material "dashboard.key" $clientCertificate.Key -}}
{{- end -}}
{{- range $key := list "ca.crt" "server.crt" "server.key" "dashboard.crt" "dashboard.key" -}}
{{- $_ := required (printf "headless service identity missing %s" $key) (index $material $key) -}}
{{- end -}}
{{- $_ := set .Values "_headlessMaterial" $material -}}
{{- end -}}
{{- toJson .Values._headlessMaterial -}}
{{- end -}}

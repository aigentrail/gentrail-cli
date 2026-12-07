{{- define "gentrail.ownerUpdateConfiguration" -}}
{{- $root := .root -}}
{{- $component := index $root.Values .component -}}
{{- $selection := $component.ownerUpdates | default dict -}}
{{- $ids := $selection.bindings | default list -}}
{{- if $ids -}}
{{- if eq .component "headless" -}}
{{- if ne (int $component.replicaCount) 1 -}}{{ fail "scoped owner updates require one publisher replica and Recreate upgrades" }}{{- end -}}
{{- end -}}
{{- $bindings := include "gentrail.natsHintBindings" $root | fromJson -}}
{{- if gt (len $ids) 32 -}}{{ fail "scoped owner update binding count invalid" }}{{- end -}}
{{- $seen := dict -}}
{{- $routes := dict -}}
{{- $configuration := list -}}
{{- range $id := $ids -}}
{{- if or (hasKey $seen $id) (not (hasKey $bindings $id)) -}}{{ fail "scoped owner update binding missing or repeated" }}{{- end -}}
{{- $_ := set $seen $id true -}}
{{- $binding := index $bindings $id -}}
{{- $route := printf "%s/%s" $binding.organization $binding.owner -}}
{{- if hasKey $routes $route -}}{{ fail "scoped owner update route repeated" }}{{- end -}}
{{- $_ := set $routes $route true -}}
{{- if ne (toString ($binding.wireVersion | default 1)) "2" -}}{{ fail "scoped owner updates require explicit v2 grants" }}{{- end -}}
{{- $grant := merge (dict "id" $id) (deepCopy $binding) -}}
{{- $directory := printf "/var/run/gentrail/owner-updates/%s" $id -}}
{{- $configuration = append $configuration (dict "grant" $grant "binding_file" (printf "%s/binding.json" $directory) "credentials_file" (printf "%s/client.json" $directory) "ca_file" (printf "%s/ca.crt" $directory)) -}}
{{- end -}}
{{- dict "address" "tls://nats:4222" "bindings" $configuration | toJson -}}
{{- else -}}
{{- dict | toJson -}}
{{- end -}}
{{- end -}}

{{- define "gentrail.ownerUpdateMounts" -}}
{{- $configuration := include "gentrail.ownerUpdateConfiguration" . | fromJson -}}
{{- if $configuration }}
- name: owner-updates-configuration
  mountPath: /var/run/gentrail/owner-updates/configuration
  readOnly: true
{{- range $binding := $configuration.bindings }}
- name: owner-updates-{{ $binding.grant.id }}
  mountPath: {{ printf "/var/run/gentrail/owner-updates/%s" $binding.grant.id }}
  readOnly: true
{{- end }}
{{- end -}}
{{- end -}}

{{- define "gentrail.ownerUpdateVolumes" -}}
{{- $configuration := include "gentrail.ownerUpdateConfiguration" . | fromJson -}}
{{- if $configuration }}
- name: owner-updates-configuration
  configMap:
    name: {{ .component }}-owner-updates
    items: [{key: configuration.json, path: configuration.json}]
{{- $role := .role -}}
{{- range $binding := $configuration.bindings }}
- name: owner-updates-{{ $binding.grant.id }}
  secret:
    secretName: nats-hint-{{ $binding.grant.id }}-{{ $role }}
    defaultMode: 0440
    items:
      - {key: binding.json, path: binding.json}
      - {key: client.json, path: client.json}
      - {key: ca.crt, path: ca.crt}
{{- end }}
{{- end -}}
{{- end -}}

{{- define "gentrail.ownerUpdateEnv" -}}
{{- $configuration := include "gentrail.ownerUpdateConfiguration" . | fromJson -}}
{{- if $configuration }}
- name: OWNER_UPDATES_NATS_CONFIG
  value: /var/run/gentrail/owner-updates/configuration/configuration.json
{{- end -}}
{{- end -}}

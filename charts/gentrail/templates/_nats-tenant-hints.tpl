{{- define "gentrail.natsHintBindings" -}}
{{- $configuration := .Values.nats.tenantHints | default dict -}}
{{- $bindings := $configuration.bindings | default dict -}}
{{- $policy := required "NATS tenant hint policy is required" (.Files.Get "files/nats-tenant-hints.json") | mustFromJson -}}
{{- if not $configuration.enabled -}}
{{- if $bindings -}}{{ fail "NATS tenant hint bindings require explicit enablement" }}{{- end -}}
{{- else -}}
{{- if or (eq (len $bindings) 0) (gt (len $bindings) (int $policy.grants_max)) -}}
{{- fail "NATS tenant hint binding count invalid" -}}
{{- end -}}
{{- range $id, $binding := $bindings -}}
{{- if not (regexMatch $policy.grant_pattern $id) -}}{{ fail "NATS tenant hint grant ID invalid" }}{{- end -}}
{{- $fields := 4 -}}
{{- if hasKey $binding "wireVersion" -}}
{{- $fields = 5 -}}
{{- if not (has (toString $binding.wireVersion) (list "1" "2")) -}}{{ fail "NATS tenant hint wire version unsupported" }}{{- end -}}
{{- end -}}
{{- if ne (len $binding) $fields -}}{{ fail "NATS tenant hint binding fields invalid" }}{{- end -}}
{{- range $field, $_ := $binding -}}
{{- if not (has $field (list "organization" "owner" "subscriber" "revision" "wireVersion")) -}}{{ fail "NATS tenant hint binding fields invalid" }}{{- end -}}
{{- end -}}
{{- range $field := list "organization" "owner" "subscriber" -}}
{{- $value := required (printf "NATS tenant hint %s required" $field) (index $binding $field) -}}
{{- if not (regexMatch $policy.identifier_pattern $value) -}}{{ fail "NATS tenant hint deployment binding invalid" }}{{- end -}}
{{- end -}}
{{- if not (regexMatch $policy.grant_pattern (required "NATS tenant hint revision required" $binding.revision)) -}}{{ fail "NATS tenant hint revision invalid" }}{{- end -}}
{{- end -}}
{{- end -}}
{{- toJson $bindings -}}
{{- end -}}

{{- define "gentrail.natsHintMaterial" -}}
{{- $root := .root -}}
{{- $material := .material -}}
{{- $bindings := include "gentrail.natsHintBindings" $root | fromJson -}}
{{- $previous := deepCopy $material -}}
{{- range $key, $_ := $previous -}}
{{- if hasPrefix "hint-" $key -}}{{- $_ := unset $material $key -}}{{- end -}}
{{- end -}}
{{- range $id, $binding := $bindings -}}
{{- $descriptor := merge (dict "id" $id) (deepCopy $binding) | toJson -}}
{{- $key := printf "hint-%s.binding" $id -}}
{{- $reuse := eq (index $previous $key | default "") $descriptor -}}
{{- $_ := set $material $key $descriptor -}}
{{- range $role := list "publisher" "subscriber" -}}
{{- $passwordKey := printf "hint-%s-%s.password" $id $role -}}
{{- $password := "" -}}
{{- if $reuse -}}{{- $password = index $previous $passwordKey | default "" -}}{{- end -}}
{{- if not $password -}}{{- $password = randAlphaNum 64 -}}{{- end -}}
{{- if or (lt (len $password) 32) (gt (len $password) 256) -}}{{ fail "NATS tenant hint credential length invalid" }}{{- end -}}
{{- $_ := set $material $passwordKey $password -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "gentrail.natsHintUsers" -}}
{{- $root := .root -}}
{{- $material := .material -}}
{{- $bindings := include "gentrail.natsHintBindings" $root | fromJson -}}
{{- $policy := $root.Files.Get "files/nats-tenant-hints.json" | mustFromJson -}}
{{- range $id, $binding := $bindings }}
{{- $bindingPolicy := $policy -}}
{{- if eq (toString ($binding.wireVersion | default 1)) "2" -}}
{{- $bindingPolicy = $root.Files.Get "files/nats-tenant-hints-v2.json" | mustFromJson -}}
{{- end -}}
{{- $subject := printf "%s.%s.%s" $bindingPolicy.subject_prefix $binding.organization $binding.owner -}}
{{- range $role := list "publisher" "subscriber" }}
{{- $user := printf "hint-%s-%s" $id $role -}}
{{- $permissions := index $bindingPolicy.roles $role | toRawJson | replace "$SUBJECT" $subject }}
    {user: {{ $user | quote }}, password: {{ index $material (printf "%s.password" $user) | quote }}, permissions: {{ $permissions }}},
{{- end -}}
{{- end -}}
{{- end -}}

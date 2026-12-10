#!/usr/bin/env bash
set -euo pipefail

# Back up current charts
cp -a charts/onecitizen /tmp/onecitizen-before-parameterization
cp -a charts/askgov /tmp/askgov-before-parameterization

# DEV baseline values
cat > charts/onecitizen/values.yaml <<'YAML'
replicas:
  myguyanaAdminBackend: 1
  myguyanaAdminFrontend: 1
  onecitizenBackend: 1
  onecitizenFrontend: 1

images:
  myguyanaAdminBackend: "ekdigital/onecitizen-nonprod:myguyana-admin-dev-backend-v6@sha256:0861f7356c7fe963700ef96e7dcb022e9c5281cee168e3d3fff105f9593dc6ca"
  myguyanaAdminFrontend: "ekdigital/onecitizen-nonprod:myguyana-admin-dev-frontend-v6@sha256:ef9242cb78f8050c2693bff0839c71902c2ae1703c56617a23c7eeca895ff7a7"
  onecitizenBackend: "ekdigital/onecitizen-nonprod:dev-backend-v147"
  onecitizenFrontend: "ekdigital/onecitizen-nonprod:dev-frontend-v146"
  postgres: "postgres:16"

storage:
  postgres: 50Gi

resources:
  myguyanaAdminBackend:
    requests:
      cpu: 50m
      memory: 128Mi
    limits:
      memory: 512Mi
  myguyanaAdminFrontend:
    requests:
      cpu: 10m
      memory: 32Mi
    limits:
      memory: 128Mi
  onecitizenBackend:
    requests:
      cpu: 100m
      memory: 192Mi
    limits:
      memory: 512Mi
  onecitizenFrontend:
    requests:
      cpu: 50m
      memory: 64Mi
    limits:
      memory: 128Mi
YAML

cat > charts/askgov/values.yaml <<'YAML'
replicas:
  api: 1
  litellm: 1
  phoenix: 1
  presidioAnalyzer: 1
  presidioAnonymizer: 1

images:
  api: "ekdigital/askgov-nonprod:dev-api-6d314e319dac64dc41f76f00eba88fd95b683c4d"
  litellm: "docker.litellm.ai/berriai/litellm-database:v1.105.3"
  phoenix: "arizephoenix/phoenix:version-21.1.0"
  presidioAnalyzer: "ghcr.io/data-privacy-stack/presidio-analyzer:2.2.364"
  presidioAnonymizer: "ghcr.io/data-privacy-stack/presidio-anonymizer:2.2.364"
  postgres: "pgvector/pgvector:0.8.7-pg17"

storage:
  postgres: 20Gi

resources:
  api:
    requests:
      cpu: 100m
      memory: 256Mi
    limits:
      cpu: "1"
      memory: 2Gi
  litellm:
    requests:
      cpu: 250m
      memory: 512Mi
    limits:
      memory: 2Gi
  phoenix:
    requests:
      cpu: 250m
      memory: 512Mi
    limits:
      cpu: "1"
      memory: 2Gi
  presidioAnalyzer:
    requests:
      cpu: 250m
      memory: 1Gi
    limits:
      memory: 2Gi
  presidioAnonymizer:
    requests:
      cpu: 100m
      memory: 256Mi
    limits:
      memory: 1Gi
YAML

# Replace deployment fields with Helm values
parameterize_deployment() {
  local chart="$1" file="$2" key="$3"
  local path="charts/$chart/templates/$file"

  TPL="{{ .Values.replicas.$key }}"
  export TPL
  yq -i '.spec.replicas = strenv(TPL)' "$path"
  sed -i 's/replicas: "{{/replicas: {{/; s/}}"$/}}/' "$path"

  TPL="{{ .Values.images.$key }}"
  export TPL
  yq -i '.spec.template.spec.containers[0].image = strenv(TPL)' "$path"

  for field in requests.cpu requests.memory limits.cpu limits.memory; do
    value_path="${field//./.}"
    TPL="{{ .Values.resources.$key.$value_path }}"
    export TPL
    yq -i ".spec.template.spec.containers[0].resources.$field = strenv(TPL)" "$path"
  done
}

parameterize_deployment onecitizen deployment-myguyana-admin-backend.yaml myguyanaAdminBackend
parameterize_deployment onecitizen deployment-myguyana-admin-frontend.yaml myguyanaAdminFrontend
parameterize_deployment onecitizen deployment-onecitizen-backend.yaml onecitizenBackend
parameterize_deployment onecitizen deployment-onecitizen-frontend.yaml onecitizenFrontend

parameterize_deployment askgov deployment-askgov-api.yaml api
parameterize_deployment askgov deployment-askgov-litellm.yaml litellm
parameterize_deployment askgov deployment-askgov-phoenix.yaml phoenix
parameterize_deployment askgov deployment-askgov-presidio-analyzer.yaml presidioAnalyzer
parameterize_deployment askgov deployment-askgov-presidio-anonymizer.yaml presidioAnonymizer

# Parameterize database images and storage
for spec in \
  "onecitizen statefulset-postgres.yaml postgres" \
  "askgov statefulset-askgov-postgres.yaml postgres"
do
  read -r chart file key <<< "$spec"
  path="charts/$chart/templates/$file"

  TPL="{{ .Values.images.$key }}"
  export TPL
  yq -i '.spec.template.spec.containers[0].image = strenv(TPL)' "$path"

  TPL="{{ .Values.storage.$key }}"
  export TPL
  yq -i '.spec.volumeClaimTemplates[0].spec.resources.requests.storage = strenv(TPL)' "$path"

  yq -i 'del(.status) | del(.spec.volumeClaimTemplates[].status)' "$path"
done

echo "Parameterization completed."

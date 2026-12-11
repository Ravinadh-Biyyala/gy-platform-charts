# Citizen360 Helm chart

- Installs ConfigMap, ClusterIP Service and backend Deployment.
- Does not create PostgreSQL, PVCs, database Secrets, Ingress or HTTPRoute.
- The migration Job template is disabled by default and is rendered/applied separately by CI/CD before `helm upgrade`.
- Existing Secrets are expected: `citizen360-secrets` and `citizen360-migrator`.
- UAT must override `PDP_MODE`, `PDP_*`, `KEY_SERVICE_MODE`, issuer URLs and other environment-specific values. The defaults in `values.yaml` reflect the supplied base manifest and are development defaults, not a ready-to-deploy UAT configuration.
- The `onecitizen` namespace is expected to exist already.

Suggested pipeline order:
1. Build and push image.
2. Render/apply only `templates/migrate-job.yaml` with `migrationJob.enabled=true` and a unique `migrationJob.name` (for example `citizen360-migrate-${RUN_ID}`).
3. Wait for that Job to complete successfully.
4. Run normal `helm upgrade --install` with `migrationJob.enabled=false`.

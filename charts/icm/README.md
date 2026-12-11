# ICM Helm chart

- Preserves the supplied ICM architecture: migrations run in the Deployment initContainer.
- Installs ConfigMap, Deployment, ClusterIP Service, PodDisruptionBudget and NetworkPolicy.
- No PostgreSQL StatefulSet/PVC, Ingress or HTTPRoute.
- Existing Secrets are expected: `icm-api` and `icm-migrator`.
- The namespace must be provisioned separately with Pod Security labels:
  `pod-security.kubernetes.io/enforce=restricted` and
  `pod-security.kubernetes.io/enforce-version=latest`.
- Set the actual UAT image, OIDC issuer, allowed clients, current account key ID,
  and imagePullSecrets in the UAT values file before deployment.
- Label each approved caller namespace with `icm-caller=true`; otherwise NetworkPolicy
  will block its traffic. Ensure the cluster CNI enforces NetworkPolicy.

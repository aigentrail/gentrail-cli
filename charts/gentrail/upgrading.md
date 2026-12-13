# Upgrade a BYOC installation

Use `gentrail update --check` to review and `gentrail update` to apply a customer
deployment release. It preserves Helm settings, verifies release checksums,
uses immutable image digests, and waits for workloads and startup jobs.
Choose another target with `--stack`, `--region`, and `--profile`.
Use `--version vX.Y.Z` for a specific release and `--yes` for automation.
Interrupted Standard updates keep running in AWS; reconnect using the printed
`gentrail update --resume OPERATION_ID` command. Enterprise upgrades run on the
operator machine, which must remain connected until completion or rollback.
Windows ARM64 uses the verified x64 Helm tool through Windows emulation.

### Standard: upgrade from v0.15.4 and connect an AWS account

Download the new [Gentrail CLI](https://github.com/aigentrail/gentrail-cli/releases)
for your workstation first. The v0.15.4 CLI does not have the
`--dashboard-origin` option. Confirm a recent backup and allow for a brief
restart. Use the existing installation in Account A. Do not run `install` again.

Use your actual HTTPS dashboard origin without a path or trailing slash.
The update does not create DNS records or configure TLS. If you only have an
SSM tunnel, arrange a trusted HTTPS origin before enabling this connection.

```sh
gentrail version
gentrail update --stack STACK --region REGION --profile PROFILE \
  --dashboard-origin https://dashboard.example.com --check
gentrail update --stack STACK --region REGION --profile PROFILE \
  --dashboard-origin https://dashboard.example.com
```

Confirm that the check identifies the right installation and a newer release.
Include the origin on the first upgrade. Running the same version again does
not change its configuration. For a prerelease, add `--version TAG` to both
commands using the exact tag you downloaded.

1. Sign in at that origin and open **Integrations → AWS**. Enter Account B's
   12-digit ID and the region containing the AgentCore runtime.
1. In Account B, use the dashboard link to create the inventory role. Verify
   that it trusts the exact Account A command owner shown in the dashboard.
1. In Account A, use the second link to grant that owner permission to assume
   the new role. Keep the same external ID in both stacks. Wait for both stacks
   to complete. If a role already exists, review a change set for the existing
   stack instead of creating a duplicate.
1. Return to the dashboard, verify and save the connection, then open Account B.
   Check that the runtime ID and region match the AgentCore console.

Inventory access only lists resources. To collect traces, configure a separate
OpenTelemetry exporter with a telemetry credential and a reachable Gentrail
destination at `/v1/traces`.

### First D3 upgrade

`v0.14.0-rc.1` establishes a new deployment baseline. For an older deployment,
stop here: the rolling upgrade commands below do not perform this transition.
An operator must stop incompatible writers and executors, drain or invalidate
pending work, provision agent-bound decision credentials, and qualify the new
clients before restoring traffic. Old approvals cannot satisfy new obligations.
After the D3 schema marker is installed, do not roll back to a pre-D3 binary;
preserve records and use a forward fix. Fresh installations can use D3 directly.

The manual procedure below is for operators using Helm. Updating the CLI or changing
a CloudFormation `RepoBranch` parameter does not update the running application.
The commands below use Helm 3 and the default release and namespace, `gentrail`.
Adjust them if your installation uses different names.
For Helm 4, replace `--atomic` with `--rollback-on-failure` in the upgrade
command. Both versions support the readiness and job waits shown below.

## Product chart 0.2.0 packaging boundary

Vendor services are no longer in the product chart. Remove the top-level
`docsServer`, `marketingConsole`, `metabase`, and `metabaseSync` entries from
saved product values, including disabled entries. Also remove vendor-only
`irsa.docsServer`, `irsa.marketingConsole`, `irsa.metabaseSync` and
`image.references` entries for `docs-server`, `marketing-console`,
`metabase-sync`, and `license-gateway`. The schema rejects these settings rather
than ignoring them. Current customer profiles no longer supply them.

If an existing installation persisted those settings, do not use an update path
that blindly preserves the old values. Prepare reviewed, cleaned values and use
the manual Helm procedure below without `--reuse-values`. Retain the original
values and release for rollback. Customer installations should not run these
vendor services; hosted installations that did must follow the separate
[vendor namespace cutover](../../../infra/k3s-apps/INTERNAL_TOOLS.md) before upgrading.

## Before upgrading

Choose a published release and review its release notes and migration requirements.
Confirm that a recent database backup and any required storage backups are
available. Helm rollback restores application manifests; it does not reverse
database migrations or restore deleted data.

Use the installation's existing AWS account, region, database, storage, and
encryption keys. Application updates normally do not require recreating its
CloudFormation stack. Keep custom image references, enabled modules, identity
configuration, and external secret references in the reviewed deployment values.

## Access the cluster

For standard, open an AWS Session Manager session to the node identified by the
stack's `InstanceId` output. For example, from your workstation:

```sh
aws cloudformation describe-stacks --stack-name gentrail --region us-west-2 \
  --query 'Stacks[0].Outputs[?OutputKey==`InstanceId`].OutputValue' --output text
aws ssm start-session --target YOUR_INSTANCE_ID --region us-west-2
```

Use your own stack name, region, instance ID, and AWS profile. Inside that node
session, become root and select the existing k3s cluster:

```sh
sudo -i
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
```

For enterprise, use a workstation with Helm and `kubectl`, and configure access
to the existing EKS cluster:

```sh
aws eks update-kubeconfig --name YOUR_CLUSTER_NAME --region us-west-2
```

Check the target before changing anything:

```sh
kubectl config current-context
helm list --namespace gentrail
helm history gentrail --namespace gentrail
```

On standard, use `k3s kubectl` if `kubectl` is not on the node's path.

## Prepare the release and values

Work in a private directory. Saved Helm values can contain credentials and
license material. Record the current revision for recovery.

```sh
umask 077
mkdir gentrail-upgrade
cd gentrail-upgrade
TARGET_VERSION=v0.15.15-rc.2
helm get values gentrail --namespace gentrail -o yaml > current-values.yaml
helm history gentrail --namespace gentrail > history-before.txt
git clone --depth 1 --branch "$TARGET_VERSION" \
  https://github.com/aigentrail/gentrail-cli.git release
```

Review `current-values.yaml` against the new chart defaults. Preserve your
installation-specific settings and remove options the target release no longer
supports. If the installation has no user-supplied values, use an empty YAML
mapping (`{}`) instead of `null`.

Create `upgrade-values.yaml` to select the target release. Replace the example
version if you chose another release:

```yaml
image:
  tag: v0.15.15-rc.2
```

If `image.references` contains digest-pinned overrides, update each enabled
component to the target release's image digest. Digest overrides take precedence
over `image.tag`. Preserve custom registry authentication when using private
images. Do not mix a new chart with old application images by leaving overrides
unchanged.

## Apply and verify

```sh
helm upgrade gentrail ./release/charts/gentrail --namespace gentrail \
  --reset-values -f current-values.yaml -f upgrade-values.yaml \
  --atomic --wait --wait-for-jobs --timeout 15m
helm status gentrail --namespace gentrail
kubectl --namespace gentrail get pods
kubectl --namespace gentrail get jobs
```

The chart runs its database preflight and broker bootstrap where enabled. Check
that those jobs succeed as well as checking application readiness.
Verify the enabled applications, the installed image references, and a real
customer workflow: use an existing API key, read a stored policy or trace, and
send new activity through ingestion and evaluation. Check that the license,
authentication settings, and retained data are still available.

Publishing a release or updating the CLI does not perform these steps for you.

## Failure and rollback

`--atomic` attempts to roll back an unsuccessful application upgrade. Inspect
`helm history`, pod status, and failed job logs before retrying. A successful
rollback still needs the application and data checks above.

If a later check reveals a problem, and the previous application version is
compatible with the current database schema, choose the previous known-good
revision from Helm history:

```sh
helm rollback gentrail PREVIOUS_REVISION --namespace gentrail --wait --timeout 15m
```

If a migration prevents running the previous version, follow the release's data
recovery procedure instead. Preserve the database and storage while diagnosing;
teardown and reinstall are not rollback operations.

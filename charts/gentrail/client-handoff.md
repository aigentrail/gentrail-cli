# Linux EC2 client handoff

**DRAFT — NOT READY TO SEND.** Release qualification for the complete flow is
pending. No supported stable release for this flow has been qualified. A
prerelease is not a stable substitute.

## Monitoring must not control agent execution

The default handoff is observe/report only. Do not install the Go Claude
enforcement hook, set `GENTRAIL_DECIDE_ENDPOINT`, enable an SDK enforcer, or add
synchronous approval or telemetry requests to an agent's execution path as part
of monitoring setup. Inline enforcement requires a separate explicit choice.
Preserve existing explicit policies and client settings during upgrades rather
than silently disabling enforcement that an operator already selected.

The selected customer artifact must be verified to install new framework catalog
rules in shadow mode. Do not assume a generic build selects that default. This
does not make an existing enforcement client passive. The separate Rust `gentrail-local`
defaults to offline observation but does not export to a BYOC receiver. A
connected, nonblocking Claude monitoring selection is still an integration gap.
Do not present either client as a verified substitute for that missing flow.
There is no current SaaS-to-local connection in this handoff.

Before release, prove that a default would-block finding is visible while the
agent continues, that no approval hold is created, and that receiver slowness or
unavailability cannot pause execution. Qualify AgentCore exporter behavior in
the actual runtime separately. Local server fixtures do not prove that an
exporter is off the runtime's request path.

## Discovery and telemetry are separate prerequisites

Cross-account discovery lets the workload identity in Account A assume the
read-only inventory role in Account B and find its runtimes. The inventory
templates do not configure runtime exporters, grant telemetry credentials or
make a telemetry endpoint reachable. A saved connection and discovered runtime
are not proof of monitoring.

Use inventory templates with verified provenance for the pinned supported
release. A mutable public template URL alone does not establish that provenance.

Telemetry requires a supported exporter and authenticated TLS ingress reachable
from the actual runtime network in Account B. Dashboard HTTPS access alone does
not prove that route. Verify normal certificate and hostname validation, scoped
telemetry authorization, and persisted invocation/tool correlation.

**The direct AgentCore-to-Lattice path failed in isolated qualification with
`EHOSTUNREACH`, before TLS or HTTP.** Delivery was demonstrated only through a
temporary test-only TCP relay. That relay is not a supported customer deployment
path. Do not assume, provision or recommend a customer relay, private bridge or
custom exporter dial override. Require a reachable, supported TLS ingress for
the installed release. If no such path is documented and verified, stop and
report the blocker before applying the upgrade or connecting Account B.

After qualification, use the selected prompt independently. Neither requires
a repository checkout or unpublished helper.

## A — upgrade once, ready for monitoring

> Upgrade our existing Gentrail v0.15.4 AWS Account A Linux EC2 Standard deployment directly to the supported published stable release that supports AgentCore monitoring. Use matching public release artifacts and instructions, verify checksums and the direct upgrade path, and pin that tag throughout. Verify that this artifact installs new catalog rules in monitoring-only mode. Observe and report only. Do not install inline Claude enforcement hooks, set GENTRAIL_DECIDE_ENDPOINT, or enable synchronous decision/approval calls. Preserve existing explicit rule modes. Use existing local short-lived access, never request or expose secrets. Ask together for missing nonsecret details. Before applying, verify backups and schema-aware recovery, trusted HTTPS dashboard routing, and a supported authenticated TLS telemetry ingress reachable from Account B's actual runtime network. Treat read-only cross-account discovery as separate from exporter, credential and ingress setup. Direct AgentCore-to-Lattice delivery failed in qualification. Do not assume or create a relay or custom exporter dial override. Stop if no reachable supported ingress is documented and verified. Preview the single in-place update with the dashboard origin and all appliance-side prerequisites for B, including routed integration commands and the correct workload identity. Obtain approval before inspection or changes. Preserve data, keys, IAM, endpoints and connections. Verify ready workloads, real private sign-in, retained data and monitoring prerequisites. Resume interrupted work. Never reinstall, substitute an RC or defer B prerequisites to a second update. Do not connect B yet. Stop if any prerequisite is unsupported or unproven.

## B — connect and prove actual monitoring

> Add AWS Account B's Bedrock AgentCore runtime to our SAME existing Gentrail Linux EC2 deployment in Account A and verify actual monitoring, not just inventory. Independently verify the installed stable release, HTTPS sign-in, routed workload identity and a supported authenticated TLS telemetry ingress reachable from B's actual runtime network. Verify that this artifact installs new catalog rules in monitoring-only mode. Read-only role assumption and runtime discovery do not configure exporters, credentials or ingress. Direct AgentCore-to-Lattice delivery failed in qualification. Do not assume or create a relay or custom exporter dial override. Stop if no reachable supported ingress is documented and verified. Observe and report only. Do not install inline Claude enforcement hooks, set GENTRAIL_DECIDE_ENDPOINT, or enable synchronous decision/approval calls. Preserve existing explicit rule modes. Do not upgrade or repair A. Use matching public instructions and templates, existing short-lived access, and ask together for missing nonsecret identifiers. Never request or expose secrets. Preview least-privilege B trust, A assumption rights, exporter/network changes and bounded invocation costs. Preserve existing resources and connections, obtain approval before each change, and read saved state before retrying uncertain writes. Reload the saved active B connection and match runtime ID, ARN and region independently. Configure the supported exporter with a privately supplied scoped telemetry credential. Invoke a synthetic runtime and tool call, then verify their trace, session, tool correlation and authenticated organization in Gentrail's persisted data and dashboard. Recheck A unchanged. Stop and report blockers rather than treating discovery or HTTP acceptance as monitoring success.

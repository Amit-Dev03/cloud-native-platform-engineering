# 09 — Reliability and chaos engineering revision guide

## Reliability loop
Define SLO -> observe signals -> identify failure mode -> design safe experiment -> run in isolated environment -> measure impact -> write postmortem -> implement corrective action.

## Chaos Mesh
The included PodChaos manifest is an example. Check CRD compatibility and selectors before applying. Do not run scheduled chaos by default. Always scope to a disposable namespace and have a stop/rollback procedure.

## Postmortem
Record impact, timeline, root cause, contributing factors, resolution, and tracked corrective actions. Focus on system causes rather than blame.

## Questions
- What is the difference between an SLI, SLO, and SLA?
- Why run chaos experiments?
- What is blast radius?
- What makes a postmortem actionable?

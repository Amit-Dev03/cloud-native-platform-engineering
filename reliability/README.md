# Reliability engineering lab

Do not apply chaos experiments to production. Start with a disposable test environment, a narrow selector, a short duration, and an explicit rollback/stop plan.

For a one-time experiment, remove the scheduler section from the PodChaos object, apply it, observe rollout recovery, then delete the experiment:
```bash
kubectl apply -f reliability/chaos/pod-kill.yaml
kubectl get podchaos -n sample-app
kubectl get pods -n sample-app -w
kubectl delete -f reliability/chaos/pod-kill.yaml
```

The scheduled experiment is intentionally commented out in the runbook because unattended recurring disruption is not a safe default. Before running, inspect the CRD schema for your installed Chaos Mesh version and confirm the selector matches only the demo application.

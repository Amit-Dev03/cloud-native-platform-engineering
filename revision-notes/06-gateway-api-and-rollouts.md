# 06 — Gateway API and Argo Rollouts revision guide

## Gateway API objects
GatewayClass selects the controller. Gateway defines listeners. HTTPRoute attaches routing rules to a Gateway and points to Services.

## Request path
Client -> cloud load balancer -> Envoy Gateway -> HTTPRoute -> Service -> Pod.

## Rollouts
Argo Rollouts replaces Deployment for the sample app. It creates stable/canary ReplicaSets and progresses through weighted steps. The included sample uses basic replica-based canary weights; it does not configure Envoy Gateway traffic splitting integration. Do not interpret replica weights as precise request-level traffic weights.

## Questions
- How does HTTPRoute attach to a Gateway?
- What is the difference between GatewayClass and Gateway?
- What does canary mean?
- Why is replica-weight canary not equivalent to L7 traffic splitting?

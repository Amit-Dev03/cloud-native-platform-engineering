# Cloud-Native Platform Engineering on AWS EKS

**An end-to-end Kubernetes platform demonstrating Infrastructure as Code, GitOps, progressive delivery, modern networking, DevSecOps, observability, and reliability engineering.**

[![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA?logo=terraform)](https://terraform.io/)
[![AWS EKS](https://img.shields.io/badge/AWS-EKS-FF9900?logo=amazonaws)](https://aws.amazon.com/eks/)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-Orchestration-326CE5?logo=kubernetes)](https://kubernetes.io/)
[![Argo CD](https://img.shields.io/badge/GitOps-ArgoCD-EF7B4D?logo=argo)](https://argo-cd.readthedocs.io/)
[![Jenkins](https://img.shields.io/badge/CI-Jenkins-D24939?logo=jenkins)](https://www.jenkins.io/)

---

## Master Architecture

```mermaid
flowchart TB
    subgraph AWS[AWS Infrastructure]
        VPC[VPC<br/>Public and Private Subnets]
        EKS[Amazon EKS]
        VPC --> EKS
    end

    Developer[Developer] --> GitHub[GitHub Repository]

    GitHub --> Jenkins[Jenkins CI]
    GitHub --> Terraform[Terraform IaC]

    Terraform --> AWS

    Jenkins --> Trivy[Trivy]
    Jenkins --> TruffleHog[TruffleHog]
    Jenkins --> Syft[Syft]

    Trivy --> Cosign[Cosign]
    TruffleHog --> Cosign
    Syft --> Cosign

    Cosign --> ECR[Amazon ECR]
    ECR --> EKS

    EKS --> ArgoCD[Argo CD]
    ArgoCD --> Helm[Helm Charts]

    Helm --> Rollouts[Argo Rollouts]
    Helm --> Addons[Platform Add-ons]

    Rollouts --> Services[Stable and Canary Services]
    Services --> GatewayAPI[Kubernetes Gateway API]
    GatewayAPI --> Envoy[Envoy Gateway]
    Envoy --> External[External Traffic]

    Addons --> Istio[Istio Service Mesh]
    External --> Istio

    Istio --> ServiceA[Service A]
    Istio --> ServiceB[Service B]

    ServiceA --> Observability[Observability]
    ServiceB --> Observability

    Observability --> Prometheus[Prometheus]
    Observability --> Loki[Loki]
    Observability --> Tempo[Tempo]

    Prometheus --> Grafana[Grafana]
    Loki --> Grafana
    Tempo --> Grafana

    subgraph Reliability[Reliability Engineering]
        Chaos[Chaos Mesh]
        Failure[Failure Simulation]
        Incident[Incident Analysis]
        Postmortem[Postmortems]

        Chaos --> Failure
        Failure --> Incident
        Incident --> Postmortem
    end

    EKS -. monitoring -.-> Prometheus
    ServiceA -. traces and logs -.-> Observability
    ServiceB -. traces and logs -.-> Observability
    Reliability --> EKS
```

## README Index

| Chapter | Focus | Architecture view |
|---|---|---|
| [1. Overview](#1-overview) | Project purpose and engineering objectives | Delivery and platform outcome |
| [2. Technology Stack](#2-technology-stack) | Tools grouped by responsibility | Technology capability map |
| [3. High-Level Architecture](#3-high-level-architecture) | How every major architecture chapter combines | Composition map |
| [4. Architecture Responsibilities](#4-architecture-responsibilities) | Infrastructure, CI/CD, networking, security, observability, reliability | Responsibility diagrams |
| [5. Repository Structure](#5-repository-structure) | Filesystem and ownership map | Repository topology |
| [6. Implementation Roadmap](#6-implementation-roadmap) | Dependency-ordered build path | Build sequence |
| [7. Engineering Principles](#7-engineering-principles) | Design constraints | Principle-to-system map |
| [8. Definition of Done](#8-definition-of-done) | Completion evidence | Validation map |
| [9. Project Philosophy](#9-project-philosophy) | Learning and engineering philosophy | Feedback loop |

## Complete Learning Guides

- AWS/EKS edition: [CLOUD-NATIVE-PLATFORM-ENGINEERING-GUIDE.md](CLOUD-NATIVE-PLATFORM-ENGINEERING-GUIDE.md)
- Google Cloud/GKE edition: [gcp-guide/README.md](gcp-guide/README.md) — mind-map index with focused chapters and detailed reference

Both guides are detailed, first-principles runbooks for rebuilding, operating, troubleshooting, and extending the platform.

---

## 1. Overview

This project aims to design and implement a cloud-native platform on Amazon EKS using Infrastructure as Code, GitOps, modern Kubernetes networking, automated security controls, and comprehensive observability.

The objective is to demonstrate how a Kubernetes platform can be provisioned, deployed, secured, monitored, and operated using industry-standard cloud-native technologies.

Rather than focusing on a basic application deployment, this project focuses on the engineering challenges involved in building and operating a production-oriented Kubernetes platform.

### Engineering Objectives

- Provision AWS infrastructure and Kubernetes clusters using reusable Terraform modules.
- Establish declarative application delivery using Argo CD and Helm.
- Implement progressive application delivery using Argo Rollouts.
- Configure modern Kubernetes traffic management using Gateway API and Envoy Gateway.
- Implement service-to-service communication security using Istio.
- Automate container security scanning, SBOM generation, image signing, and admission control.
- Establish centralized metrics, logs, and distributed tracing.
- Simulate infrastructure and application failures to understand reliability engineering.
- Document incidents, root causes, remediation strategies, and operational learnings.

---

## 2. Technology Stack

| Domain | Technologies |
|---|---|
| Infrastructure as Code | Terraform |
| Cloud Infrastructure | AWS, Amazon VPC, Amazon EKS, IAM, IRSA, Amazon ECR |
| Containerization | Docker |
| GitOps | Argo CD |
| Application Packaging | Helm |
| Progressive Delivery | Argo Rollouts |
| Kubernetes Networking | Gateway API, Envoy Gateway |
| Service Mesh | Istio |
| CI/CD | Jenkins |
| Vulnerability Scanning | Trivy |
| Secret Detection | TruffleHog |
| Software Bill of Materials | Syft |
| Container Image Signing | Cosign |
| Admission Control | Kyverno |
| Metrics | Prometheus |
| Visualization | Grafana |
| Telemetry | OpenTelemetry |
| Log Aggregation | Loki |
| Distributed Tracing | Tempo |
| Chaos Engineering | Chaos Mesh |
| Reliability Engineering | Incident Analysis, Postmortems |

### Technology Capability Map

```mermaid
flowchart LR
    subgraph Foundation[Infrastructure and Delivery]
        Terraform[Terraform]
        AWS[AWS and EKS]
        Docker[Docker]
        Jenkins[Jenkins]
        GitOps[Argo CD and Helm]
    end

    subgraph Runtime[Runtime and Traffic]
        Rollouts[Argo Rollouts]
        Gateway[Gateway API and Envoy]
        Mesh[Istio]
    end

    subgraph Assurance[Security and Operations]
        Security[Trivy, TruffleHog, Syft, Cosign, Kyverno]
        Metrics[Prometheus and Grafana]
        Logs[OpenTelemetry and Loki]
        Traces[Tempo]
        Chaos[Chaos Mesh and Postmortems]
    end

    Terraform --> AWS
    AWS --> Docker
    Docker --> Jenkins
    Jenkins --> GitOps
    GitOps --> Rollouts
    Rollouts --> Gateway
    Gateway --> Mesh
    Security --> GitOps
    Mesh --> Metrics
    Mesh --> Logs
    Logs --> Traces
    Traces --> Metrics
    Chaos --> Runtime
```

---

## 3. High-Level Architecture

The platform is implemented across infrastructure, delivery, runtime, observability, and reliability layers.

```mermaid
flowchart TB
    subgraph AWS[AWS Infrastructure]
        VPC[VPC<br/>Public and Private Subnets]
    end

    Developer[Developer] --> GitHub[GitHub Repository]

    GitHub --> Jenkins[Jenkins CI]
    GitHub --> Terraform[Terraform IaC]

    Terraform --> AWS
    VPC --> EKS[Amazon EKS]

    Jenkins --> Trivy[Trivy]
    Jenkins --> TruffleHog[TruffleHog]
    Jenkins --> Syft[Syft]

    Trivy --> Cosign[Cosign]
    TruffleHog --> Cosign
    Syft --> Cosign

    Cosign --> ECR[Amazon ECR]
    ECR --> EKS

    EKS --> ArgoCD[Argo CD]
    ArgoCD --> Helm[Helm Charts]

    Helm --> Rollouts[Argo Rollouts]
    Helm --> Addons[Platform Add-ons]

    Rollouts --> Stable[Stable and Canary Services]
    Stable --> GatewayAPI[Kubernetes Gateway API]
    GatewayAPI --> Envoy[Envoy Gateway]
    Envoy --> External[External Traffic]

    Addons --> Istio[Istio Service Mesh]
    External --> Istio

    Istio --> ServiceA[Service A]
    Istio --> ServiceB[Service B]

    ServiceA --> Observability[Observability]
    ServiceB --> Observability

    Observability --> Prometheus[Prometheus]
    Observability --> Loki[Loki]
    Observability --> Tempo[Tempo]

    Prometheus --> Grafana[Grafana]
    Loki --> Grafana
    Tempo --> Grafana

    subgraph Reliability[Reliability Engineering]
        Chaos[Chaos Mesh]
        Failure[Failure Simulation]
        Incident[Incident Analysis]
        Postmortem[Postmortems]

        Chaos --> Failure
        Failure --> Incident
        Incident --> Postmortem
    end

    EKS -. monitoring -.-> Prometheus
    ServiceA -. traces and logs -.-> Observability
    ServiceB -. traces and logs -.-> Observability

    Reliability --> EKS
```

The diagram separates infrastructure control, software delivery, runtime networking, telemetry, and controlled reliability testing.

*This is the intended logical architecture. Individual components will be integrated progressively as implementation advances.*

---

## 4. Architecture Responsibilities

### 4.1 Infrastructure Layer

**Terraform + AWS**

Terraform will provision and manage the underlying cloud infrastructure.

Planned resources:

- VPC and subnet architecture.
- Internet and NAT connectivity.
- EKS cluster.
- Managed node groups.
- IAM roles and policies.
- IAM Roles for Service Accounts (IRSA).
- Amazon ECR repositories.
- Terraform remote state management.

**Objective:** Reproducible infrastructure provisioning without manually creating cloud resources through the AWS console.

### 4.2 CI/CD and GitOps Layer

**Jenkins + Argo CD + Helm**

Jenkins will handle continuous integration and image delivery workflows.

Argo CD will manage continuous deployment and maintain the desired state of Kubernetes resources from Git.

Helm will provide application packaging and configuration management.

Argo Rollouts will introduce progressive delivery capabilities.

Planned workflows:

- Automated application builds.
- Container image generation.
- Security scanning.
- Image publishing to ECR.
- Git-based deployment configuration.
- Automated synchronization through Argo CD.
- Canary deployments and rollout analysis.

**Objective:** Establish a clear separation between continuous integration and GitOps-based continuous delivery.

### 4.3 Networking Layer

**Kubernetes Gateway API + Envoy Gateway + Istio**

Networking will be divided into two responsibilities.

**North-South Traffic:**

Envoy Gateway will implement Kubernetes Gateway API for external application traffic.

Planned capabilities:

- GatewayClass and Gateway configuration.
- HTTPRoute resources.
- Host-based and path-based routing.
- Header-based routing.
- Traffic splitting.
- TLS termination.

**East-West Traffic:**

Istio will manage service-to-service communication.

Planned capabilities:

- Service discovery and traffic management.
- Mutual TLS (mTLS).
- Workload identity.
- Authorization policies.
- Traffic observability.
- Service-to-service troubleshooting.

**Objective:** Demonstrate modern Kubernetes traffic management and service communication security without duplicating ingress responsibilities.

### 4.4 Security Layer

**DevSecOps and Software Supply-Chain Security**

Security controls will be integrated into the application delivery lifecycle.

| Tool | Responsibility |
|---|---|
| Trivy | Container image and vulnerability scanning |
| TruffleHog | Secret detection |
| Syft | SBOM generation |
| Cosign | Container image signing |
| Kyverno | Kubernetes admission policies |

Planned security workflow:

1. Scan source repositories for exposed secrets.
2. Build container images.
3. Scan images for vulnerabilities.
4. Generate SBOM artifacts.
5. Sign container images.
6. Push verified artifacts to Amazon ECR.
7. Enforce image signature verification through Kyverno policies.

**Objective:** Establish security controls throughout the software supply chain rather than treating security as a final deployment step.

### 4.5 Observability Layer

**Prometheus + Grafana + OpenTelemetry + Loki + Tempo**

The platform will provide visibility into infrastructure, Kubernetes workloads, and application behavior.

| Component | Responsibility |
|---|---|
| Prometheus | Metrics collection |
| Grafana | Dashboards and visualization |
| OpenTelemetry | Telemetry instrumentation and collection |
| Loki | Log aggregation |
| Tempo | Distributed tracing |

Planned capabilities:

- Kubernetes cluster monitoring.
- Node and pod resource utilization.
- Application metrics.
- Centralized application logs.
- Distributed request tracing.
- Correlation between metrics, logs, and traces.

**Objective:** Develop an observability system that helps identify performance degradation and investigate application failures.

### 4.6 Reliability Engineering

**Chaos Mesh + Incident Analysis + Postmortems**

Reliability testing will introduce controlled failures into the platform.

Planned scenarios:

- Pod termination and recovery.
- CPU and memory stress.
- OOMKilled workloads.
- Network latency.
- Network connectivity failures.
- Application rollout failures.

Each experiment will have:

- Failure hypothesis.
- Expected system behavior.
- Observed behavior.
- Monitoring evidence.
- Root-cause analysis.
- Recovery procedure.
- Preventive actions.

**Objective:** Understand how distributed systems behave during failures and develop practical incident-response skills.

---

## 5. Repository Structure

The repository will evolve as implementation progresses.

```text
cloud-native-platform/
│
├── terraform/
│   ├── modules/
│   │   ├── vpc/
│   │   ├── eks/
│   │   ├── iam/
│   │   └── ecr/
│   │
│   ├── environments/
│   │   └── dev/
│   │
│   └── bootstrap/
│
├── jenkins/
│   ├── Jenkinsfile
│   └── scripts/
│
├── applications/
│   ├── service-a/
│   └── service-b/
│
├── helm/
│
├── argocd/
│   ├── applications/
│   └── app-of-apps/
│
├── argo-rollouts/
│   ├── rollouts/
│   └── analysis-templates/
│
├── networking/
│   ├── gateway-api/
│   ├── envoy-gateway/
│   └── istio/
│
├── security/
│   ├── trivy/
│   ├── trufflehog/
│   ├── syft/
│   ├── cosign/
│   └── kyverno/
│
├── observability/
│   ├── prometheus/
│   ├── grafana/
│   ├── opentelemetry/
│   ├── loki/
│   └── tempo/
│
├── reliability/
│   ├── chaos-mesh/
│   └── experiments/
│
├── postmortems/
│
├── docs/
│   ├── architecture/
│   ├── implementation/
│   └── troubleshooting/
│
└── README.md
```

### Repository Ownership Topology

```mermaid
flowchart TB
    Root[Repository] --> Infra[terraform]
    Root --> CI[jenkins]
    Root --> App[application]
    Root --> Package[helm and argo-rollouts]
    Root --> GitOps[gitops]
    Root --> Network[networking]
    Root --> Security[security]
    Root --> Observe[observability]
    Root --> Reliable[reliability]
    Root --> Docs[docs and revision-notes]

    Infra --> AWS[AWS Infrastructure]
    CI --> Registry[Amazon ECR]
    App --> Registry
    Package --> Cluster[Amazon EKS]
    GitOps --> Cluster
    Network --> Cluster
    Security --> Cluster
    Observe --> Cluster
    Reliable --> Cluster
    Docs --> Root
```

---

## 6. Implementation Roadmap

Implementation will follow dependency order rather than installing all technologies simultaneously.

| Phase | Scope | Status |
|---|---|---|
| 01 | Repository setup and architecture documentation | In Progress |
| 02 | Terraform and AWS infrastructure | Not Started |
| 03 | AWS EKS cluster provisioning | Not Started |
| 04 | Jenkins CI pipeline and ECR integration | Not Started |
| 05 | Argo CD and Helm GitOps setup | Not Started |
| 06 | Argo Rollouts and progressive delivery | Not Started |
| 07 | Gateway API and Envoy Gateway | Not Started |
| 08 | Istio service mesh | Not Started |
| 09 | DevSecOps integration | Not Started |
| 10 | Observability stack | Not Started |
| 11 | Chaos engineering and postmortems | Not Started |
| 12 | Documentation and operational validation | Not Started |

### Architecture View

```mermaid
flowchart LR
    Foundation[Repository and Documentation] --> Infra[Terraform and AWS]
    Infra --> Cluster[Amazon EKS]
    Cluster --> CI[Jenkins and ECR]
    CI --> GitOps[Argo CD and Helm]
    GitOps --> Delivery[Argo Rollouts]
    Delivery --> Traffic[Gateway API and Envoy]
    Traffic --> Mesh[Istio]
    Mesh --> Security[Kyverno and Supply Chain]
    Security --> Observe[Prometheus and Telemetry]
    Observe --> Reliable[Chaos and Postmortems]
    Reliable --> Validate[Documentation and Validation]
```

---

## 7. Engineering Principles

This project will follow these principles:

- **Infrastructure as Code:** Infrastructure must be reproducible and version-controlled.
- **Git as the Source of Truth:** Kubernetes desired state must be managed through Git.
- **Automation First:** Avoid unnecessary manual deployment operations.
- **Least Privilege:** IAM roles and Kubernetes permissions should follow least-privilege principles.
- **Security by Design:** Integrate security controls into the delivery lifecycle.
- **Observability:** Systems should expose sufficient telemetry for diagnosis.
- **Failure Testing:** Validate recovery mechanisms through controlled experiments.
- **Documentation:** Every major architectural decision and operational issue should be documented.
- **Cost Awareness:** Use appropriate AWS resources, monitor consumption, and destroy temporary infrastructure when not required.

### Architecture View: Engineering Principles

```mermaid
flowchart LR
    Principles[Engineering Principles] --> IaC[Infrastructure as Code]
    Principles --> Git[Git Source of Truth]
    Principles --> Automation[Automation]
    Principles --> Least[Least Privilege]
    Principles --> Security[Security by Design]
    Principles --> Observe[Observability]
    Principles --> Failure[Failure Testing]
    Principles --> Docs[Documentation]
    Principles --> Cost[Cost Awareness]

    IaC --> Platform[Reliable Cloud-Native Platform]
    Git --> Platform
    Automation --> Platform
    Least --> Platform
    Security --> Platform
    Observe --> Platform
    Failure --> Platform
    Docs --> Platform
    Cost --> Platform
```

---

## 8. Definition of Done

The project will be considered complete when:

- [ ] AWS infrastructure can be provisioned using Terraform.
- [ ] EKS can be created and accessed through documented procedures.
- [ ] Jenkins can build, scan and publish application images.
- [ ] Argo CD can deploy applications from Git.
- [ ] Argo Rollouts can execute progressive deployments.
- [ ] Gateway API and Envoy Gateway can route external traffic.
- [ ] Istio can secure and manage service-to-service communication.
- [ ] Kyverno can enforce image signature verification.
- [ ] Observability components can collect and display telemetry.
- [ ] Chaos experiments can demonstrate controlled failure scenarios.
- [ ] Postmortems document investigated failures and remediation.
- [ ] Infrastructure can be safely destroyed and recreated.

### Architecture View: Completion Evidence

```mermaid
flowchart LR
    Provision[Provision Infrastructure] --> Deploy[Deploy Applications]
    Deploy --> Route[Route Traffic]
    Route --> Secure[Verify Security]
    Secure --> Observe[Collect Telemetry]
    Observe --> Test[Run Chaos]
    Test --> Document[Write Postmortems]
    Document --> Recreate[Destroy and Recreate]
```

---

## 9. Project Philosophy

The purpose of this repository is not to demonstrate how many tools can be installed on Kubernetes.

It is to demonstrate how individual cloud-native technologies work together to create a reliable, secure, observable, and automated platform.

Every implementation phase should answer three questions:

1. What engineering problem are we solving?
2. Why did we choose this particular technology or architecture?
3. How can we demonstrate that the solution actually works?

**Build it. Break it. Debug it. Document it.**

### Architecture View

```mermaid
flowchart LR
    Problem[What engineering problem?] --> Choice[Why this technology?]
    Choice --> Evidence[How do we prove it works?]
    Evidence --> Failure[Break and Observe]
    Failure --> Learn[Diagnose and Learn]
    Learn --> Document[Document and Improve]
    Document --> Problem
```

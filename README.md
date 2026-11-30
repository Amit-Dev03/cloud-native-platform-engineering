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

## Project Index

| Section | What it demonstrates |
|---|---|
| [Overview](#1-overview) | Project scope, motivation, and engineering outcomes |
| [Technology Stack](#2-technology-stack) | Production-oriented platform technologies |
| [Platform Lifecycle](#platform-lifecycle) | What happens from commit through reliability testing |
| [Architecture Responsibilities](#4-architecture-responsibilities) | Ownership boundaries across infrastructure and runtime |
| [Repository Structure](#5-repository-structure) | Organization of infrastructure and platform code |
| [Implementation Roadmap](#6-implementation-roadmap) | Dependency order and implementation phases |
| [Engineering Principles](#7-engineering-principles) | Standards used to design and operate the platform |
| [Definition of Done](#8-definition-of-done) | Validation criteria and operational proof |

## Detailed Documentation

- AWS/EKS learning and rebuild guide: [CLOUD-NATIVE-PLATFORM-ENGINEERING-GUIDE.md](CLOUD-NATIVE-PLATFORM-ENGINEERING-GUIDE.md)
- Google Cloud/GKE equivalent guide: [gcp-guide/README.md](gcp-guide/README.md)

---

## Platform Lifecycle

The platform follows a clear control and data path. Infrastructure provisioning is managed separately from continuous integration and GitOps deployment.

```mermaid
flowchart LR
    subgraph Step1[1. Source]
        Commit[Application or Platform Change]
        Commit --> Git[GitHub Repository]
    end

    subgraph Step2[2. Infrastructure]
        Terraform[Terraform Plan and Apply]
        Terraform --> VPC[VPC and Private Subnets]
        VPC --> EKS[Amazon EKS]
        Terraform --> ECR[Amazon ECR]
    end

    subgraph Step3[3. Continuous Integration]
        Git --> Jenkins[Jenkins Pipeline]
        Jenkins --> Secret[TruffleHog Secret Scan]
        Jenkins --> Source[Trivy Source Scan]
        Jenkins --> SBOM[Syft SBOM]
        Jenkins --> Build[Docker Image Build]
        Build --> Push[Push Immutable Image]
        Push --> ECR
        Secret --> Sign[Cosign Signature]
        Source --> Sign
        SBOM --> Sign
        Sign --> ECR
    end

    subgraph Step4[4. GitOps Deployment]
        Jenkins -->|Update Image Tag in Git| Git
        Git --> ArgoCD[Argo CD]
        ArgoCD --> Helm[Helm Render]
        Helm --> Rollout[Argo Rollout]
        Rollout --> Stable[Stable and Canary Services]
    end

    subgraph Step5[5. Runtime Traffic]
        Client[External Client] --> Envoy[Envoy Gateway]
        Envoy --> Gateway[Gateway API]
        Gateway --> Stable
        Stable --> App[FastAPI Application Pods]
    end

    subgraph Step6[6. Platform Security]
        App <-->|mTLS| Mesh[Istio Service Mesh]
        Mesh --> Policy[Kyverno Admission and Authorization]
    end

    subgraph Step7[7. Observability]
        App --> Metrics[Prometheus Metrics]
        App --> OTel[OpenTelemetry]
        OTel --> Loki[Loki Logs]
        OTel --> Tempo[Tempo Traces]
        Metrics --> Grafana[Grafana Dashboards]
        Loki --> Grafana
        Tempo --> Grafana
    end

    subgraph Step8[8. Reliability]
        Grafana --> Hypothesis[Failure Hypothesis]
        Hypothesis --> Chaos[Chaos Mesh]
        Chaos --> Recovery[Pod, Rollout, and Node Recovery]
        Recovery --> Incident[Incident Analysis]
        Incident --> Postmortem[Postmortem and Preventive Actions]
    end
```

### What happens at each step

| Step | Process | Result |
|---|---|---|
| 1. Source | An application or platform change is committed to GitHub. | Git becomes the auditable source of desired state. |
| 2. Infrastructure | Terraform plans and applies AWS VPC, IAM, EKS, and ECR resources. | Reproducible cloud and Kubernetes infrastructure is available. |
| 3. Continuous integration | Jenkins scans source and Git history, builds the image, creates an SBOM, and signs the immutable digest. | A verified artifact is available in Amazon ECR. |
| 4. GitOps deployment | Jenkins updates the Helm image tag in Git; Argo CD reconciles Git with EKS. | Kubernetes desired state changes through an audited Git workflow. |
| 5. Progressive delivery | Helm creates an Argo Rollout and stable/canary services. | Traffic is promoted gradually instead of replacing every pod at once. |
| 6. Traffic and service security | Envoy Gateway applies north-south routing; Istio secures east-west communication. | External and service-to-service traffic have separate ownership. |
| 7. Observability | Prometheus, OpenTelemetry, Loki, and Tempo collect runtime evidence; Grafana correlates it. | Operators can diagnose performance and failures. |
| 8. Reliability | Chaos Mesh introduces controlled failure and recovery is measured. | Recovery behavior becomes evidence and prevention becomes documented action. |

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

---

## 3. Architecture Summary

The platform separates infrastructure control, software delivery, runtime traffic, service security, telemetry, and reliability engineering. The architecture is shown at the top and in the Platform Lifecycle section.

---

## 4. Architecture Responsibilities

### 4.1 Infrastructure Layer

**Terraform + AWS**

Terraform provisions and manages the underlying cloud infrastructure.

Implemented resources:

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

Jenkins handles continuous integration and image delivery.

Argo CD manages continuous deployment and maintains the desired state of Kubernetes resources from Git.

Helm provides application packaging and configuration management.

Argo Rollouts provides progressive delivery capabilities.

Implemented workflows:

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

Envoy Gateway implements Kubernetes Gateway API for external application traffic.

Implemented capabilities:

- GatewayClass and Gateway configuration.
- HTTPRoute resources.
- Host-based and path-based routing.
- Header-based routing.
- Traffic splitting.
- TLS termination.

**East-West Traffic:**

Istio manages service-to-service communication.

Implemented capabilities:

- Service discovery and traffic management.
- Mutual TLS (mTLS).
- Workload identity.
- Authorization policies.
- Traffic observability.
- Service-to-service troubleshooting.

**Objective:** Demonstrate modern Kubernetes traffic management and service communication security without duplicating ingress responsibilities.

### 4.4 Security Layer

**DevSecOps and Software Supply-Chain Security**

Security controls are integrated throughout the application delivery lifecycle.

| Tool | Responsibility |
|---|---|
| Trivy | Container image and vulnerability scanning |
| TruffleHog | Secret detection |
| Syft | SBOM generation |
| Cosign | Container image signing |
| Kyverno | Kubernetes admission policies |

Implemented security workflow:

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

The platform provides visibility into infrastructure, Kubernetes workloads, and application behavior.

Implemented capabilities:

- Kubernetes cluster monitoring.
- Node and pod resource utilization.
- Application metrics.
- Centralized application logs.
- Distributed request tracing.
- Correlation between metrics, logs, and traces.

**Objective:** Develop an observability system that helps identify performance degradation and investigate application failures.

### 4.6 Reliability Engineering

**Chaos Mesh + Incident Analysis + Postmortems**

Reliability testing introduces controlled failures into the platform.

Implemented scenarios:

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

---

## 6. Implementation Roadmap

Implementation is organized by dependency order rather than installing every technology simultaneously.

| Phase | Scope | Status |
|---|---|---|
| 01 | Repository and architecture documentation | Complete |
| 02 | Terraform and AWS infrastructure | Implemented; AWS apply required |
| 03 | Amazon EKS and ECR provisioning | Implemented; AWS apply required |
| 04 | Jenkins CI and image delivery | Pipeline implemented; Jenkins host setup required |
| 05 | Argo CD and Helm GitOps | Implemented; real repository configuration required |
| 06 | Argo Rollouts progressive delivery | Implemented |
| 07 | Gateway API and Envoy Gateway | Implemented; DNS and TLS remain environment-specific |
| 08 | Istio service mesh | Implemented; injection policy requires workload compatibility review |
| 09 | DevSecOps and signing | Implemented; real signing key and enforcement review required |
| 10 | Prometheus, Grafana, Loki, Tempo, and OTel | Implemented as a lab stack; persistence remains environment-specific |
| 11 | Chaos experiments and postmortems | Implemented as controlled lab assets |
| 12 | Operational documentation and validation | Complete |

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

---

## 8. Definition of Done

The project is complete when the following evidence is available:

- [x] AWS infrastructure can be provisioned using Terraform.
- [x] EKS can be created and accessed through documented procedures.
- [x] Jenkins pipeline can build, scan, sign, and publish application images.
- [x] Argo CD can deploy applications from Git.
- [x] Argo Rollouts can execute progressive deployments.
- [ ] Gateway API and Envoy Gateway have external DNS and TLS configured.
- [x] Istio manifests and east-west policy examples are implemented.
- [ ] Kyverno signature enforcement is enabled only after public-key validation.
- [x] Observability components are defined and application OTLP instrumentation is implemented.
- [x] Chaos experiments and postmortem documentation are provided.
- [x] Infrastructure teardown and recreation procedures are documented.

---

## 9. Project Philosophy

The purpose of this repository is not to demonstrate how many tools can be installed on Kubernetes.

It is to demonstrate how individual cloud-native technologies work together to create a reliable, secure, observable, and automated platform.

Every implementation phase should answer three questions:

1. What engineering problem are we solving?
2. Why did we choose this particular technology or architecture?
3. How can we demonstrate that the solution actually works?

**Build it. Break it. Debug it. Document it.**

# ADR 0002: Argo CD as the only GitOps controller

**Status:** Accepted

Argo CD is the sole GitOps reconciler. Flux is intentionally excluded to avoid overlapping ownership and to keep the operational model unambiguous.

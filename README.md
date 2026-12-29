# BoldDocServer on Kubernetes

[BoldDocServer](https://www.bolddocserver.com/) is a self-hosted solution from Syncfusion for viewing and editing Word, Excel, PowerPoint, PDF, and image files in the browser. It connects to host applications through WOPI (Web Application Open Platform Interface).

This repository provides resources for deploying BoldDocServer on a Kubernetes cluster.

## Prerequisites

- A Kubernetes cluster
- [kubectl](https://kubernetes.io/docs/tasks/tools/#kubectl) and [Helm](https://helm.sh/docs/intro/install/)
- [Traefik](https://doc.traefik.io/traefik/) or [HAProxy](https://www.haproxy.com/documentation/kubernetes-ingress/) ingress controller
- A storage class that supports `ReadWriteMany`
- BoldDocServer license key and spell-check dictionary package
- A public hostname with a trusted TLS certificate and private key
- Redis (for collaborative editing, which is on by default in the kubectl method)

## Deployment

Choose one method:

- [Deploy using Helm](helm/README.md)
- [Deploy using kubectl](deploy/README.md)

## Documentation and support

- [BoldDocServer documentation](https://docs.bolddocserver.com/overview), including supported formats and integrations
- [Support portal](https://support.bolddocserver.com/)

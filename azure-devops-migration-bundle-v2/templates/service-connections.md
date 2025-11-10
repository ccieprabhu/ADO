# Service Connections Recreation Template

Secrets and tokens cannot be exported. Please recreate the following in the **Target Org/Project**.

| Name | Type | Scope | Target Subscription/Endpoint | Notes |
|------|------|-------|------------------------------|-------|
| example-azure | AzureRM | Project | Sub: <GUID> | Use same SPN/App registration |
| example-github | GitHub | Project | org/repo | Requires new token |
| example-docker | Docker Registry | Project | registry.hub.docker.com | Username/password or PAT |

Use `scripts/*/list-service-connections.*` to enumerate current endpoints in the Source org for reference.

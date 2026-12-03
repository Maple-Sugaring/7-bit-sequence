# Maple Sugaring documentation

[Project overview](../README.md) · [System architecture](architecture.md) · [Maintainer handoff](HANDOFF.md)

| Task | Guide |
| --- | --- |
| Run the project locally | [Setup and development](setup-development.md) · [Configuration](configuration.md) |
| Explore without hardware | [Sponsor demo](../DEMO.md) · [Mock logins](roles-and-logins.md#mock-logins-one-per-role) |
| Work on the web app | [Frontend routes and transports](frontend.md) · [Frontend package](../Maple-Sugar-FE/README.md) |
| Work on the API | [Backend overview](backend.md) · [Backend reference](../Maple-Sugar-BE/docs/README.md) |
| Check API paths or database tables | [HTTP API](../Maple-Sugar-BE/docs/api.md) · [Database schema](../Maple-Sugar-BE/docs/ddl.md) |
| Understand volunteer access and scheduling | [Roles and logins](roles-and-logins.md) · [Shift schedule](schedule.md) |
| Assemble or flash hardware | [Hardware](hardware.md) · [Browser flasher](deploy-and-flasher.md) · [Load cell platforms](../hardware/platforms/README.md) |
| Run the Pi gateway | [Pi setup](../gateway/raspberry-pi/README.md) · [Sensor ingest API](../Maple-Sugar-BE/docs/api.md#sensor-ingest) |
| Deploy or diagnose the field stack | [RLES deployment](deploy-rles.md) · [Host setup](../deploy/rit/README.md) · [Operations](operations.md) · [Troubleshooting](troubleshooting.md) |
| Run or extend automated tests | [Development commands](setup-development.md#commands) · [Backend testing](../Maple-Sugar-BE/docs/testing.md) |

## Historical references

[Changelog](CHANGELOG.md), [unused code audit](code-audit.md), [gate review script](gate-review-demo.md), and the [retired EC2 deployment](../terraform/README.md) describe earlier project milestones. Design records live in [planning](../.planning) and [design notes](superpowers). Follow the task guides above for current setup and deployment instructions.

API paths in these docs are Express paths unless they include `/api`. Browser and gateway requests use the public prefix, which nginx or Vite strips before forwarding. Preserve JSON field names such as `Node_Code` and `Recorded_At` when changing the data layer. See the [request path](architecture.md#request-path).

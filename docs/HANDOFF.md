# Maintainer handoff

[Docs index](README.md) · [Local setup](setup-development.md) · [Operations](operations.md)

This handoff was reviewed against `main` at [`eee2a2c`](https://github.com/Maple-Sugaring/7-bit-sequence/commit/eee2a2c4f4ed81142067602cd725d2a0e5699bc1), which includes the collection ice reweigh workflow. Use `git diff eee2a2c..HEAD -- <path>` to check later changes to the component you are maintaining.

| Responsibility | Where to start |
| --- | --- |
| Confirm the deployed commit and inspect application logs | [RLES deployment](deploy-rles.md) · [Health and logs](operations.md#health-and-logs) |
| Provision users or restore Calendar access | [Roles and logins](roles-and-logins.md) · [Shift schedule](schedule.md#google-calendar) |
| Set up or repair the field network | [Hardware](hardware.md) · [Pi gateway](../gateway/raspberry-pi/README.md) · [Troubleshooting](troubleshooting.md) |
| Rebuild the firmware served by the browser | [Flasher publishing](deploy-and-flasher.md#serving-the-firmware) |
| Trace stored data or extend the API | [Backend](backend.md) · [Schema](../Maple-Sugar-BE/docs/ddl.md) · [API](../Maple-Sugar-BE/docs/api.md) |
| Verify a change before merge | [Development checks](setup-development.md#commands) · [Backend tests](../Maple-Sugar-BE/docs/testing.md) |

## Maintenance details

- Use the RLES overlay and host env files for field deployment. Coordinate database backups and restore access with the RLES operator. The [EC2 backup instructions](../terraform/README.md#backup-verification-and-recovery) apply to the retired AWS stack.
- The API's [disk ingest spool](backend.md#persistence-and-cache) lives inside the API container with the checked-in Compose configurations. The Pi gateway has its own [forwarding retry behavior](hardware.md#raspberry-pi-gateway).
- Use the browser's mock transport for local UI experiments or the server's Test mode for database-backed scenarios. The [data mode guide](backend.md#live-and-test-data) explains the difference.
- Native firmware tests need a host C++ toolchain. Board firmware and physical calibration are covered in the [hardware guide](hardware.md) and [flasher guide](deploy-and-flasher.md).

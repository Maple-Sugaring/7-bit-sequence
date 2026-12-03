# Changelog

Selected project milestones in reverse chronological order. See [the Git history](https://github.com/Maple-Sugaring/7-bit-sequence/commits/main/) for the full record.

| Date | Commit | Change |
| --- | --- | --- |
| 2026-11-23 | [#160](https://github.com/Maple-Sugaring/7-bit-sequence/pull/160) | Ice reweigh can pick up a fresh reading after restarting the node. When no fresh reading is available, the collection records that it was not reweighed. |
| 2026-11-19 | [#157](https://github.com/Maple-Sugaring/7-bit-sequence/pull/157) | Updated the bucket limits to 5 gallons of liquid and 6 gallons with ice. |
| 2026-11-09 | [#148](https://github.com/Maple-Sugaring/7-bit-sequence/pull/148) | Expanded Test mode history for the RLES demo. |
| 2026-11-09 | [#142](https://github.com/Maple-Sugaring/7-bit-sequence/pull/142) | Added audited measurement corrections and separate Live/Test data. |
| 2026-10-25 | #126 | **Node firmware 2.0.** Rewritten in modules with host unit tests (`pio test -e native`). A missing or unpowered HX711 is now a `load-cell` fault instead of a fake 0.00 lb reading. A DT/SCK swap is detected and corrected. Faults are confirmed over three bursts. Battery voltage and percentage come from the solar pack on the SH1.25-2P port (no value when there is no pack), with low-pack deep sleep. Light sleep between reports, plus a 2-minute service mode on boot or PRG. Hardware-I2C OLED, task watchdog, pinned library versions. The API resolves a node's other fault alerts when a new fault arrives. The gateway stops reporting a missing battery as 100% and accepts 16-character codes. `scripts/publish-web-flasher.sh` publishes the image (firmware 2.0.0). |
| 2026-10-05 | `ca2e170` | **Real field data (#26).** Deploy page; browser Heltec flasher with prebuilt `field` firmware under `Maple-Sugar-FE/public/firmware/`; node firmware reads a real HX711 load cell (tare, calibration, faults, interval downlink); gateway firmware and the Raspberry Pi USB gateway app; `POST /nodes`, `/gateways`, node details and interval routes; `deploy_nodes` capability (Admin and MSS); migrations 009 to 011 (two tracked nodes, `rf_tag` and `notes`, drop fixture metrics and alerts); `clearSeededData` on boot; node health watch, housekeeping jobs, ingest spool buffer; email and SMS alert notifications; dashboard, collection, notifications, and schedule polish; offline collection queue; nginx `/firmware/` no-cache. |
| 2026-09-30 | `24e09f2` | **Mock logins per role (#23).** Login page shows one button per role in mock mode. |
| 2026-09-25 | `c023634` | Discord notification reduced to one link. |
| 2026-09-25 | `408580f` | Discord webhook sends a custom User-Agent. |
| 2026-09-25 | `52ec18e` | CI: notify Discord on pushes to `main`. |
| 2026-09-25 | `9fecff1` | CI: frontend checks run on every pull request. |
| 2026-09-25 | `697260d` | **Sensor data endpoint (#8).** `POST /ingest` with gateway token. |
| 2026-09-25 | `68401f8` | CI: frontend lint and build. |
| 2026-09-25 | `f53da17` | Enzo's frontend and backend as the new baseline (#1). |
| 2026-09-17 | `fd45927` | Remove `node_modules`, add to `.gitignore`. |
| 2026-09-02 | `334322c` | Initial commit with `README.txt`. |


See the [maintainer handoff](HANDOFF.md) for the current deployment and operating guides.

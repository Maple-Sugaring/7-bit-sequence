# Unused code audit

Snapshot of `main` at [`eee2a2c`](https://github.com/Maple-Sugaring/7-bit-sequence/commit/eee2a2c4f4ed81142067602cd725d2a0e5699bc1) for [issue #162](https://github.com/Maple-Sugaring/7-bit-sequence/issues/162).

## Unreferenced modules, styles, and dependencies

| Item | Evidence |
| --- | --- |
| [`KpiCard.jsx`](../Maple-Sugar-FE/src/components/charts/KpiCard.jsx) and [`gauge.jsx`](../Maple-Sugar-FE/src/components/gauge.jsx) | Knip found no callers in the frontend entries, lazy routes, or tests. The gauge owns the only import of [`gauge.css`](../Maple-Sugar-FE/src/css/gauge.css). |
| Frontend `dashboard.css`, `header.css`, `notifications.css`, and `table.css` | No imports or stylesheet links in tracked source. [Styles directory](../Maple-Sugar-FE/src/css) |
| [`login.css`](../Maple-Sugar-FE/src/css/login.css) | No application import. The [color token test](../Maple-Sugar-FE/test/colorTokens.test.js) still reads it. |
| Frontend `@mui/x-data-grid` | Declared in the [frontend manifest](../Maple-Sugar-FE/package.json) with no tracked source references outside dependency metadata. |
| Frontend `@mui/x-charts` | The [unreferenced gauge](../Maple-Sugar-FE/src/components/gauge.jsx) is its only source consumer. |
| Backend `dayjs` | Declared in the [backend manifest](../Maple-Sugar-BE/package.json) with no backend import or CLI use. The frontend has its own active dependency. |
| [`calendarRedirectUri`](../Maple-Sugar-BE/src/config.js#L122) | The property is only declared. Sign-in and Calendar reauthorization use the main OAuth callback. |
| CAD parameters `M6_CSK_D`, `M8_TNUT_D`, `PILOT_D`, `V3_RING_TOP`, and `WIRE_HOLE_D` | Vulture flagged these and a tracked-source search found only their definitions. [CAD parameters](../hardware/platforms/params.py) |
| [`societies` table](../Maple-Sugar-BE/migrations/001_baseline.sql#L110) | The only SQL reference is its creation. External queries and deployed data were outside this audit. |

## Exports without detected consumers

Knip inspected both npm packages with tests and package scripts included. These exports have no detected importing consumer. Some functions and constants still have callers inside their own file, so the finding applies to the export surface. For example, [`loadFieldFirmware`](../Maple-Sugar-FE/src/hardware/heltecFlash.js#L36) and [`weightAfterIceError`](../Maple-Sugar-BE/src/business/collections.js#L44) are called locally.

The transport selector accesses [`setAuthToken`](../Maple-Sugar-FE/src/data/apiClient.js#L17) and `request` through an object, and Vercel loads [`api/feedback.js`](../Maple-Sugar-FE/api/feedback.js) as a file-based endpoint. Those paths have callers. Firmware console commands and npm CLI scripts have their own entry points. The Pi's `index` function is registered by Flask for `/`.

### Frontend

| Source under `Maple-Sugar-FE/src` | Exports without detected importers |
| --- | --- |
| `business/aggregation.js` | [`SEMESTERS`](../Maple-Sugar-FE/src/business/aggregation.js#L28), [`maximum`](../Maple-Sugar-FE/src/business/aggregation.js#L75), [`minimum`](../Maple-Sugar-FE/src/business/aggregation.js#L80), [`groupBy`](../Maple-Sugar-FE/src/business/aggregation.js#L86) |
| `business/alertSchedule.js` | [`bucketNumber`](../Maple-Sugar-FE/src/business/alertSchedule.js#L32), [`noteForAlert`](../Maple-Sugar-FE/src/business/alertSchedule.js#L40) |
| `business/calibration.js` | [`CHECK_TOLERANCE_LB`](../Maple-Sugar-FE/src/business/calibration.js#L13) |
| `business/nodeMapStatus.js` | [`FAULT_ALERT_TYPES`](../Maple-Sugar-FE/src/business/nodeMapStatus.js#L54) |
| `business/permissions.js` | [`ROLE_BY_ID`](../Maple-Sugar-FE/src/business/permissions.js#L15), [`canAll`](../Maple-Sugar-FE/src/business/permissions.js#L89) |
| `business/shelfLife.js` | [`BASE_SHELF_LIFE_HOURS`](../Maple-Sugar-FE/src/business/shelfLife.js#L17), [`shortestBatch`](../Maple-Sugar-FE/src/business/shelfLife.js#L203) |
| `business/spoilage.js` | [`SAFE_THRESHOLD_F`](../Maple-Sugar-FE/src/business/spoilage.js#L10), [`SPOILAGE_SEVERITY`](../Maple-Sugar-FE/src/business/spoilage.js#L21) |
| `business/sugarContent.js` | [`USDA_GRADES`](../Maple-Sugar-FE/src/business/sugarContent.js#L32), [`RULE_OF_86`](../Maple-Sugar-FE/src/business/sugarContent.js#L49) |
| `business/validation.js` | [`MIN_TEMPERATURE_F`](../Maple-Sugar-FE/src/business/validation.js#L26), [`MAX_TEMPERATURE_F`](../Maple-Sugar-FE/src/business/validation.js#L27) |
| `business/weightExport.js` | [`EXPORT_COLUMNS`](../Maple-Sugar-FE/src/business/weightExport.js#L6) |
| `components/charts/SeriesChart.jsx` | [`DailyTemperatureChart`](../Maple-Sugar-FE/src/components/charts/SeriesChart.jsx#L54), [`DailyFlowChart`](../Maple-Sugar-FE/src/components/charts/SeriesChart.jsx#L126), [`DailySugarChart`](../Maple-Sugar-FE/src/components/charts/SeriesChart.jsx#L140), [`SiteForecastChart`](../Maple-Sugar-FE/src/components/charts/SeriesChart.jsx#L162), [`OverlayChart`](../Maple-Sugar-FE/src/components/charts/SeriesChart.jsx#L224), [`TreeCompareChart`](../Maple-Sugar-FE/src/components/charts/SeriesChart.jsx#L266), [`TreeCompareFigure`](../Maple-Sugar-FE/src/components/charts/SeriesChart.jsx#L369) |
| `components/common/format.js` | [`ratio`](../Maple-Sugar-FE/src/components/common/format.js#L30) |
| `components/deploy/gatewayStyle.js` | [`GatewayIcon`](../Maple-Sugar-FE/src/components/deploy/gatewayStyle.js#L7) |
| `data/cache/queryCache.js` | [`get`](../Maple-Sugar-FE/src/data/cache/queryCache.js#L16), [`set`](../Maple-Sugar-FE/src/data/cache/queryCache.js#L26), [`del`](../Maple-Sugar-FE/src/data/cache/queryCache.js#L34), [`stats`](../Maple-Sugar-FE/src/data/cache/queryCache.js#L76) |
| `data/fixtures/seed.js` | [`BUCKET_STATUSES`](../Maple-Sugar-FE/src/data/fixtures/seed.js#L251), [`ALERT_TYPES`](../Maple-Sugar-FE/src/data/fixtures/seed.js#L545), [`SHIFT_TASKS`](../Maple-Sugar-FE/src/data/fixtures/seed.js#L602) |
| `data/repositories/collectionLogsRepository.js` | [`createCollectionLog`](../Maple-Sugar-FE/src/data/repositories/collectionLogsRepository.js#L13) |
| `data/repositories/nodesRepository.js` | [`getNode`](../Maple-Sugar-FE/src/data/repositories/nodesRepository.js#L23) |
| `hardware/heltecFlash.js` | [`nameHeltec`](../Maple-Sugar-FE/src/hardware/heltecFlash.js#L106), [`writeSerialCommand`](../Maple-Sugar-FE/src/hardware/heltecFlash.js#L155) |
| `routes/navigation.js` | [`NAV_ITEMS`](../Maple-Sugar-FE/src/routes/navigation.js#L13) |
| `services/alertService.js` | [`severityOf`](../Maple-Sugar-FE/src/services/alertService.js#L38) |
| `services/hooks/index.js` | [`useAsync`](../Maple-Sugar-FE/src/services/hooks/index.js#L23), [`useDashboard`](../Maple-Sugar-FE/src/services/hooks/index.js#L25), [`useSubmitReading`](../Maple-Sugar-FE/src/services/hooks/index.js#L77), [`useDeviceHealth`](../Maple-Sugar-FE/src/services/hooks/index.js#L89), [`useDailyWeather`](../Maple-Sugar-FE/src/services/hooks/index.js#L104), [`useSapCompare`](../Maple-Sugar-FE/src/services/hooks/index.js#L114), [`useSettings`](../Maple-Sugar-FE/src/services/hooks/index.js#L143), [`useGuides`](../Maple-Sugar-FE/src/services/hooks/index.js#L163) |
| `services/journalService.js` | [`saveJournalEntry`](../Maple-Sugar-FE/src/services/journalService.js#L7) |
| `services/metricsService.js` | [`getReadingsForNode`](../Maple-Sugar-FE/src/services/metricsService.js#L72) |
| `services/nodeService.js` | [`RSSI_GOOD`](../Maple-Sugar-FE/src/services/nodeService.js#L23), [`RSSI_POOR`](../Maple-Sugar-FE/src/services/nodeService.js#L24), [`BATTERY_LOW_PERCENT`](../Maple-Sugar-FE/src/services/nodeService.js#L26), [`BATTERY_CRITICAL_PERCENT`](../Maple-Sugar-FE/src/services/nodeService.js#L27), [`STALE_AFTER_MINUTES`](../Maple-Sugar-FE/src/services/nodeService.js#L29), [`batterySeverity`](../Maple-Sugar-FE/src/services/nodeService.js#L31), [`signalSeverity`](../Maple-Sugar-FE/src/services/nodeService.js#L38), [`statusSeverity`](../Maple-Sugar-FE/src/services/nodeService.js#L45), [`setMaintenanceMode`](../Maple-Sugar-FE/src/services/nodeService.js#L149) |
| `services/scheduleService.js` | [`STANDS`](../Maple-Sugar-FE/src/services/scheduleService.js#L14), [`createShift`](../Maple-Sugar-FE/src/services/scheduleService.js#L113), [`updateShift`](../Maple-Sugar-FE/src/services/scheduleService.js#L117) |
| `services/settingsService.js` | [`saveReportInterval`](../Maple-Sugar-FE/src/services/settingsService.js#L7) |
| `theme/ritColors.js` | [`loginGray`](../Maple-Sugar-FE/src/theme/ritColors.js#L22) |

### Backend

| Source under `Maple-Sugar-BE/src` | Exports without detected importers |
| --- | --- |
| `business/permissions.js` | [`ROLE_BY_ID`](../Maple-Sugar-BE/src/business/permissions.js#L16) |
| `business/retention.js` | [`MIN_RAW_RETENTION_DAYS`](../Maple-Sugar-BE/src/business/retention.js#L16), [`DEFAULT_RAW_RETENTION_DAYS`](../Maple-Sugar-BE/src/business/retention.js#L17) |
| `business/season.js` | [`currentSeason`](../Maple-Sugar-BE/src/business/season.js#L25) |
| `business/thresholds.js` | [`SAFE_THRESHOLD_F`](../Maple-Sugar-BE/src/business/thresholds.js#L15), [`FINISHED_SUGAR_PERCENT`](../Maple-Sugar-BE/src/business/thresholds.js#L22), [`RAW_SAP_TYPICAL_MIN`](../Maple-Sugar-BE/src/business/thresholds.js#L27), [`RAW_SAP_TYPICAL_MAX`](../Maple-Sugar-BE/src/business/thresholds.js#L28), [`RAW_SAP_ICE_TYPICAL_MAX`](../Maple-Sugar-BE/src/business/thresholds.js#L33) |
| `cache/redisCache.js` | [`get`](../Maple-Sugar-BE/src/cache/redisCache.js#L68), [`set`](../Maple-Sugar-BE/src/cache/redisCache.js#L79), [`del`](../Maple-Sugar-BE/src/cache/redisCache.js#L93), [`invalidatePrefix`](../Maple-Sugar-BE/src/cache/redisCache.js#L109) |
| `repositories/alertsRepository.js` | [`findAlertById`](../Maple-Sugar-BE/src/repositories/alertsRepository.js#L36) |
| `repositories/metricAggregatesRepository.js` | [`ELIGIBLE_RAW`](../Maple-Sugar-BE/src/repositories/metricAggregatesRepository.js#L19), [`mapAggregateAsMetric`](../Maple-Sugar-BE/src/repositories/metricAggregatesRepository.js#L55) |
| `repositories/nodesRepository.js` | [`findGatewayById`](../Maple-Sugar-BE/src/repositories/nodesRepository.js#L51) |
| `repositories/scheduleRepository.js` | [`findOpenTaskForAlert`](../Maple-Sugar-BE/src/repositories/scheduleRepository.js#L105) |
| `repositories/sessionsRepository.js` | [`deleteExpired`](../Maple-Sugar-BE/src/repositories/sessionsRepository.js#L124) |
| `services/calendarService.js` | [`listBusy`](../Maple-Sugar-BE/src/services/calendarService.js#L170) |
| `services/metricRetention.js` | [`retentionPolicy`](../Maple-Sugar-BE/src/services/metricRetention.js#L30) |

## Lint cleanup

The Python notifier computed a compare URL it never sent. The CAD tray builder unpacked an unused height, and the Terraform user-data retry loop assigned an unused counter. The patch removes or discards those local values. The modules, dependencies, public endpoints, migrations, and export candidates listed above remain available.

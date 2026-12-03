# Raspberry Pi gateway (USB serial)

[Hardware](../../docs/hardware.md) · [Telemetry flow](../../docs/architecture.md#data-flow-for-a-sensor-reading) · [Ingest API](../../Maple-Sugar-BE/docs/api.md#sensor-ingest)

Copy this folder onto the Pi. One process reads JSON lines from the gateway Heltec on USB and serves a local page. It does not use the SX1262 hat.

The gateway Heltec stays plugged into a USB port. On the Pi it shows up as `/dev/ttyACM0`.

## Run

```bash
sudo apt update
sudo apt install -y python3-pip python3-venv
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp config.example.env .env
python3 app.py
```

If opening the port fails with a permission error, add the user to `dialout` and sign in again:

```bash
sudo usermod -aG dialout "$USER"
ls -l /dev/ttyACM0
```

If the board is not `/dev/ttyACM0`, set `GATEWAY_SERIAL` in `.env` to the tty from that listing.

Open `http://<pi-ip>:8080` on a laptop on the same network.

The banner should move from **Waiting for packets** to **Link up** once a node OLED shows `Sent OK` and the gateway OLED shows `RX`. The field image starts at 20 seconds between packets per node. After an accepted reading, the API can set a different interval.

## Ingest POST

After the page shows the registered node codes:

1. Put the server ingest secret in `.env` as `GATEWAY_INGEST_TOKEN`. Do not commit that file.
2. Set `MAPLE_API_URL` to the deployment's public `/api/ingest` URL. For RLES see [Pointing the Raspberry Pi at it](../../deploy/rit/README.md#pointing-the-raspberry-pi-at-it).
3. Set `FORWARD_TO_SERVER=1`.
4. Leave `GATEWAY_CODE=GW-ALUMNI` unless these nodes were registered on another Pi.
5. Restart `python3 app.py`, or `sudo systemctl restart maple-gateway.service` when running as a service.

The Pi wraps each reading in a batch envelope:

```json
{
  "Gateway_Code": "GW-ALUMNI",
  "Readings": [
    {
      "Node_Code": "NODE-001",
      "Recorded_At": "2026-03-02T14:00:00.000Z",
      "Weight": 9.5,
      "Battery_Percent": 88,
      "Signal_Rssi": -74
    }
  ]
}
```

`Recorded_At` is set on the Pi. A dropped connection retries that same JSON. HTTP 201 means a new row. HTTP 200 with `Duplicate: true` means that node and timestamp were already stored. HTTP 401 is a bad token. HTTP 422 is a rejected reading. HTTP 202 with `Buffered: true` means the API spooled the batch for replay. HTTP 503 can mean the API has no `GATEWAY_INGEST_TOKEN` set.

## Tests

Install the requirements and run `python -m unittest discover -s . -p 'test_*.py'` from this directory. The receiver tests use simulated serial input and HTTP responses.

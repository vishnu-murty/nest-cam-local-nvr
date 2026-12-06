#!/usr/bin/env python3
"""Subscribe to Frigate MQTT events and send short MP4 clips to HomeOpsBot on person detection."""
import json
import os
import time
import urllib.request
import paho.mqtt.client as mqtt
import requests

BOT_TOKEN = os.environ["TELEGRAM_BOT_TOKEN"]
CHAT_ID = os.environ["TELEGRAM_CHAT_ID"]
MQTT_HOST = os.environ.get("MQTT_HOST", "mqtt")
MQTT_PORT = int(os.environ.get("MQTT_PORT", "1883"))
FRIGATE_URL = os.environ.get("FRIGATE_URL", "http://frigate:5000")


def send_clip(event_id: str, camera: str) -> None:
    clip_url = f"{FRIGATE_URL}/api/events/{event_id}/clip.mp4"
    tg_url = f"https://api.telegram.org/bot{BOT_TOKEN}/sendVideo"
    for _ in range(5):
        r = requests.get(clip_url, timeout=30)
        if r.status_code == 200 and len(r.content) > 1000:
            files = {"video": (f"{camera}_{event_id}.mp4", r.content, "video/mp4")}
            data = {"chat_id": CHAT_ID, "caption": f"Person detected on {camera}"}
            requests.post(tg_url, data=data, files=files, timeout=30)
            return
        time.sleep(2)


def on_message(_client, _userdata, msg) -> None:
    try:
        payload = json.loads(msg.payload.decode())
        if payload.get("type") != "end":
            return
        after = payload.get("after", {})
        if after.get("label") == "person":
            send_clip(after["id"], after.get("camera", "nest_cam"))
    except Exception as exc:
        print(f"Alert error: {exc}", flush=True)


def main() -> None:
    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
    client.on_message = on_message
    client.connect(MQTT_HOST, MQTT_PORT, 60)
    client.subscribe("frigate/events")
    client.loop_forever()


if __name__ == "__main__":
    main()

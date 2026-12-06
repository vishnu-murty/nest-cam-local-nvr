#!/usr/bin/env python3
"""Poll Frigate events API and send short MP4 clips to HomeOpsBot on person detection."""
import os
import time
import requests

BOT_TOKEN = os.environ["TELEGRAM_BOT_TOKEN"]
CHAT_ID = os.environ["TELEGRAM_CHAT_ID"]
FRIGATE_URL = os.environ.get("FRIGATE_URL", "http://frigate:5000")


def send_clip(event_id: str, camera: str) -> bool:
    clip_url = f"{FRIGATE_URL}/api/events/{event_id}/clip.mp4"
    tg_url = f"https://api.telegram.org/bot{BOT_TOKEN}/sendVideo"
    r = requests.get(clip_url, timeout=30)
    if r.status_code == 200 and len(r.content) > 1000:
        files = {"video": (f"{camera}_{event_id}.mp4", r.content, "video/mp4")}
        data = {"chat_id": CHAT_ID, "caption": f"Person detected on {camera}"}
        resp = requests.post(tg_url, data=data, files=files, timeout=30)
        print(f"Sent {event_id} ({camera}): {resp.status_code}", flush=True)
        return resp.ok
    return False


def main() -> None:
    seen = set()
    # Seed with existing events on startup
    try:
        evts = requests.get(f"{FRIGATE_URL}/api/events?limit=10&label=person", timeout=10).json()
        for e in evts:
            seen.add(e["id"])
    except Exception as exc:
        print(f"Seed error: {exc}", flush=True)

    print("Polling Frigate for person events...", flush=True)
    while True:
        try:
            evts = requests.get(f"{FRIGATE_URL}/api/events?limit=5&label=person", timeout=10).json()
            for e in reversed(evts):
                eid = e["id"]
                if eid not in seen and e.get("end_time") and e.get("has_clip"):
                    if send_clip(eid, e.get("camera", "nest_cam")):
                        seen.add(eid)
        except Exception as exc:
            print(f"Poll error: {exc}", flush=True)
        time.sleep(3)


if __name__ == "__main__":
    main()

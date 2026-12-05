# Architecture & Data Flow

## End-to-End Component Flowchart

```mermaid
flowchart TD
    SDM["Google SDM API / Nest Cam"] -->|WebRTC 300s TTL| GO2RTC["go2rtc\nWebRTC-to-RTSP Bridge"]
    GO2RTC -->|RTSP stream| FRIGATE["Frigate NVR"]
    FRIGATE -->|V4L2M2M| V4L2["/dev/video11\n(tmpfs ring buffer)"]
    FRIGATE -->|fMP4 10s segments| NFS["/recordings (7-day)\n/clips (30-day)\nQNAP NFSv4.1"]
    FRIGATE -->|Events| MQTT["Mosquitto MQTT"]
    MQTT -->|Notifications| HA["Home Assistant"]
    MQTT -->|Alerts| TG["Telegram Alerts"]
```

## WebRTC 300s TTL & 240s Keep-Alive Sequence

```mermaid
sequenceDiagram
    participant N as Nest Cam
    participant G as go2rtc
    participant F as Frigate NVR

    Note over N,G: WebRTC session established (300s TTL)
    G->>N: Start WebRTC stream
    N-->>G: Stream connected
    G->>F: RTSP stream available

    loop Every 240s (before 300s TTL expires)
        G->>N: Keep-alive ping
        N-->>G: Keep-alive ack
    end

    Note over G: TTL timer resets on each keep-alive

    F->>G: Request stream data
    G->>F: Video/audio frames
```
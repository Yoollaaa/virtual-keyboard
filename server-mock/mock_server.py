import asyncio
import json
import time

import websockets

HOST, PORT = "0.0.0.0", 8765
FPS = 30


def frame_points(touch_idx=None):
    """21 titik tangan buatan (koordinat 0-1). Ukuran tangan = 0.3."""
    pts = [[0.9, 0.9] for _ in range(21)]   # titik lain dijauhkan
    pts[0] = [0.5, 0.9]                      # pergelangan
    pts[9] = [0.5, 0.6]                      # pangkal jari tengah
    pts[4] = [0.35, 0.65]                    # ujung ibu jari
    if touch_idx is not None:                # jarak 0.015 / 0.3 = rasio 0.05
        pts[touch_idx] = [pts[4][0] + 0.015, pts[4][1]]
    return pts


def build_script():
    """Skenario mengetik "halo": (indeks titik yang disentuh, durasi detik)."""
    steps = [(None, 1.0)]
    # h = ghi 2x (manis_tengah, indeks 15), a = abc 1x (tengah_atas, 12),
    # l = jkl 3x (tengah_tengah, 11), o = mno 3x (telunjuk_tengah, 7)
    for idx, taps in [(15, 2), (12, 1), (11, 3), (7, 3)]:
        for _ in range(taps):
            steps.append((idx, 0.15))
            steps.append((None, 0.20))
        steps.append((None, 0.2))
    steps.append((None, 3.0))
    return steps


async def stream(ws):
    frame_id = 0
    try:
        while True:
            for touch_idx, duration in build_script():
                for _ in range(max(1, round(duration * FPS))):
                    msg = {
                        "frame_id": frame_id,
                        "timestamp": time.monotonic(),
                        "library": "MOCK",
                        "detected": True,
                        "valid_detection": True,
                        "handedness": "Right",
                        "keypoints": frame_points(touch_idx),
                        "confidence": {"type": "mock", "value": 1.0},
                    }
                    await ws.send(json.dumps(msg))
                    frame_id += 1
                    await asyncio.sleep(1 / FPS)
    except websockets.ConnectionClosed:
        pass


async def handler(ws):
    print("Client terhubung")
    sender = asyncio.create_task(stream(ws))
    try:
        async for message in ws:
            print("Dari Godot:", message)
    except websockets.ConnectionClosed:
        pass
    finally:
        sender.cancel()
        print("Client terputus")


async def main():
    async with websockets.serve(handler, HOST, PORT):
        print(f"Mock server berjalan di port {PORT}. Tekan Ctrl+C untuk berhenti.")
        await asyncio.Future()


if __name__ == "__main__":
    asyncio.run(main())
import asyncio
import json
import time

import websockets

HOST, PORT = "0.0.0.0", 8765
FPS = 30
W, H = 1920, 1080
SIMULATE_TRACKING_LOSS = True   # selipkan 2 detik tangan hilang di akhir skenario


def frame_points(touch_idx=None):
    """21 titik tangan buatan dalam piksel, lalu dinormalisasi ke 0-1.
    Ukuran tangan = 324 px (pergelangan ke pangkal jari tengah)."""
    px = [[1700.0, 1000.0] for _ in range(21)]   # titik lain dijauhkan
    px[0] = [960.0, 900.0]                         # pergelangan
    px[9] = [960.0, 576.0]                         # pangkal jari tengah
    px[4] = [700.0, 700.0]                         # ujung ibu jari
    if touch_idx is not None:                      # 16 px / 324 px = rasio ~0.05
        px[touch_idx] = [px[4][0] + 16.0, px[4][1]]
    return [{"x": round(x / W, 4), "y": round(y / H, 4)} for x, y in px]


def build_script():
    """Skenario mengetik "halo": (indeks titik yang disentuh, durasi detik).
    None = tidak menyentuh. "LOSS" = tangan tidak terdeteksi."""
    steps = [(None, 1.0)]
    # h = ghi 2x (indeks 15), a = abc 1x (12), l = jkl 3x (11), o = mno 3x (7)
    for idx, taps in [(15, 2), (12, 1), (11, 3), (7, 3)]:
        for _ in range(taps):
            steps.append((idx, 0.15))
            steps.append((None, 0.20))
        steps.append((None, 0.2))
    steps.append((None, 3.0))
    if SIMULATE_TRACKING_LOSS:
        steps.append(("LOSS", 2.0))
        steps.append((None, 1.0))
    return steps


def make_message(frame_id, touch_idx):
    lost = touch_idx == "LOSS"
    return {
        "frame_id": frame_id,
        "timestamp": time.monotonic(),
        "library": "MediaPipe Hands",
        "coordinate_unit": "normalized",
        "image_size": {"width": W, "height": H},
        "mirrored": False,
        "detected": not lost,
        "valid_detection": not lost,
        "tracking_loss": lost,
        "handedness": None if lost else "Right",
        "confidence": None if lost else {"type": "handedness_score", "score": 0.98},
        "keypoints": [] if lost else frame_points(touch_idx),
    }


async def stream(ws):
    frame_id = 1
    try:
        while True:
            for touch_idx, duration in build_script():
                for _ in range(max(1, round(duration * FPS))):
                    await ws.send(json.dumps(make_message(frame_id, touch_idx)))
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
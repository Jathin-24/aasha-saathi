"""Decode an Android Wireless-debugging pairing QR and pair/connect via adb.

Usage:
    python scripts/pair_qr.py <qr-image.png> [--connect IP:PORT] [--run]

Save a screenshot/photo of the QR code shown by
Developer options > Wireless debugging > Pair device with QR code,
then run this script immediately (pairing sessions expire quickly).
"""

import argparse
import json
import os
import re
import subprocess
import sys

import cv2


def decode_qr(path: str) -> str:
    img = cv2.imread(path)
    if img is None:
        raise SystemExit(f"Could not read image: {path}")

    detector = cv2.QRCodeDetector()
    data, _, _ = detector.detectAndDecode(img)
    if not data:
        # Small screenshots often need upscaling before detection.
        for scale in (2, 3, 4):
            bigger = cv2.resize(img, None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)
            data, _, _ = detector.detectAndDecode(bigger)
            if data:
                break
    if not data:
        ok, decoded, _, _ = detector.detectAndDecodeMulti(img)
        if ok and decoded:
            data = decoded[0]
    if not data:
        raise SystemExit("No QR code detected. Save a clearer, straight-on screenshot of the QR.")
    return data


def parse_pairing(raw: str):
    """Return (ip, port, code) from the QR payload."""
    try:
        obj = json.loads(raw)
        if isinstance(obj, str):  # some builds double-encode the JSON
            obj = json.loads(obj)
        if isinstance(obj, dict):
            ip = obj.get("ip") or obj.get("address") or obj.get("host")
            port = obj.get("port") or obj.get("pairingPort")
            code = obj.get("code") or obj.get("pairingCode")
            if ip and port and code:
                return str(ip), str(port), str(code)
    except (ValueError, TypeError):
        pass

    ip_match = re.search(r"\b(?:\d{1,3}\.){3}\d{1,3}\b", raw)
    code_match = re.search(r"\b\d{6}\b", raw)
    ports = re.findall(r"(?<!\d)(\d{4,5})(?!\d)", raw)
    if ip_match and code_match and ports:
        return ip_match.group(0), ports[0], code_match.group(0)

    raise SystemExit(f"Could not extract pairing info from QR payload:\n{raw}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("image", help="path to the QR screenshot")
    parser.add_argument("--connect", help="connection IP:PORT from the Wireless debugging screen")
    parser.add_argument("--run", action="store_true", help="launch the app after connecting")
    parser.add_argument(
        "--backend",
        default="http://192.168.31.8:8000",
        help="BACKEND_URL for flutter run",
    )
    args = parser.parse_args()

    raw = decode_qr(args.image)
    print(f"QR payload: {raw}")
    ip, port, code = parse_pairing(raw)
    print(f"Pairing with {ip}:{port}, code {code}")

    adb = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Android", "Sdk", "platform-tools", "adb.exe")
    if not os.path.exists(adb):
        raise SystemExit(f"adb not found at {adb}")

    subprocess.run([adb, "pair", f"{ip}:{port}", code])

    connect = args.connect or input(
        f"Connection address from Wireless debugging screen [{ip}:5555]: "
    ).strip()
    if not connect:
        connect = f"{ip}:5555"

    subprocess.run([adb, "connect", connect])
    devices = subprocess.run([adb, "devices"], capture_output=True, text=True).stdout
    print(devices)

    device = None
    for line in devices.splitlines():
        parts = line.split()
        if len(parts) >= 2 and parts[1] == "device" and ":" in parts[0]:
            device = parts[0]
            break

    if not device:
        raise SystemExit("No device connected. Check the connection address on the phone.")

    print(f"Connected device: {device}")
    if args.run:
        subprocess.run(
            ["flutter", "run", "-d", device, "--dart-define", f"BACKEND_URL={args.backend}"]
        )
    else:
        print(f"flutter run -d {device} --dart-define=BACKEND_URL={args.backend}")


if __name__ == "__main__":
    main()

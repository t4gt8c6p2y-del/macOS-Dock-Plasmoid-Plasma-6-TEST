#!/usr/bin/env python3
"""Mesure ce que consomment plasmashell (où vit le Dock) et KWin.

    python3 tools/mesure-dock.py            # mesure pendant 20 secondes
    python3 tools/mesure-dock.py 60         # pendant 60 secondes

Le script ne fait que lire /proc (et nvidia-smi s'il existe) : il ne modifie
rien. Comparer plusieurs mesures dans des situations différentes (Dock au repos,
souris sur le Dock, vidéo derrière le Dock, Liquid Glass activé ou non) montre
ce qui coûte.
"""
import argparse
import os
import shutil
import subprocess
import sys
import time

PROCESSES = ["plasmashell", "kwin_wayland", "kwin_x11"]


def find_pids(names):
    pids = {}
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            with open(f"/proc/{entry}/comm") as handle:
                name = handle.read().strip()
        except OSError:
            continue
        if name in names:
            pids[int(entry)] = name
    return pids


def cpu_seconds(pid):
    with open(f"/proc/{pid}/stat") as handle:
        fields = handle.read().rsplit(")", 1)[1].split()
    # Après le nom : état puis, aux positions 11 et 12, utime et stime.
    return (int(fields[11]) + int(fields[12])) / os.sysconf("SC_CLK_TCK")


def memory_mib(pid):
    try:
        with open(f"/proc/{pid}/smaps_rollup") as handle:
            for line in handle:
                if line.startswith("Pss:"):
                    return int(line.split()[1]) / 1024
    except OSError:
        pass
    return None


def size_kib(text):
    parts = text.split()
    value = int(parts[0])
    unit = parts[1] if len(parts) > 1 else "B"
    return value * {"B": 1 / 1024, "KiB": 1, "MiB": 1024, "GiB": 1024 * 1024}.get(unit, 1)


def drm_clients(pid):
    """Compteurs GPU par client DRM (pilotes libres : amdgpu, i915, xe…)."""
    clients = {}
    folder = f"/proc/{pid}/fdinfo"
    try:
        entries = os.listdir(folder)
    except OSError:
        return clients
    for entry in entries:
        try:
            with open(f"{folder}/{entry}") as handle:
                lines = handle.read().splitlines()
        except OSError:
            continue
        data = {}
        for line in lines:
            if line.startswith("drm-") and ":" in line:
                key, value = line.split(":", 1)
                data[key] = value.strip()
        if "drm-client-id" in data:
            # Plusieurs descripteurs peuvent désigner le même client.
            clients[(data.get("drm-pdev", ""), data["drm-client-id"])] = data
    return clients


def gpu_usage(before, after, seconds):
    """Occupation (%) de chaque moteur du GPU entre deux relevés."""
    engines = {}
    for key, new in after.items():
        old = before.get(key)
        if old is None:
            continue
        for name, value in new.items():
            if name.startswith("drm-engine-") and not name.startswith("drm-engine-capacity-"):
                engine = name[len("drm-engine-"):]
                delta = int(value.split()[0]) - int(old.get(name, "0").split()[0])
                engines[engine] = engines.get(engine, 0) + max(0, delta) / (seconds * 1e9) * 100
            elif name.startswith("drm-cycles-"):
                engine = name[len("drm-cycles-"):]
                total = "drm-total-cycles-" + engine
                span = int(new.get(total, "0").split()[0]) - int(old.get(total, "0").split()[0])
                if span > 0:
                    delta = int(value.split()[0]) - int(old.get(name, "0").split()[0])
                    engines[engine] = engines.get(engine, 0) + max(0, delta) / span * 100
    return engines


def video_memory_mib(clients):
    """Mémoire graphique résidente, toutes zones confondues."""
    total = 0.0
    for data in clients.values():
        prefix = "drm-resident-" if any(k.startswith("drm-resident-") for k in data) else "drm-memory-"
        for key, value in data.items():
            if key.startswith(prefix):
                total += size_kib(value)
    return total / 1024 if clients else None


def start_nvidia(seconds):
    if not shutil.which("nvidia-smi"):
        return None
    try:
        return subprocess.Popen(
            ["nvidia-smi", "pmon", "-s", "um", "-d", "1", "-c", str(max(1, int(seconds)))],
            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    except OSError:
        return None


def read_nvidia(process, pids):
    """{pid: (occupation moyenne %, mémoire vidéo Mio)} d'après nvidia-smi pmon."""
    if process is None:
        return {}
    try:
        output, _ = process.communicate(timeout=15)
    except subprocess.TimeoutExpired:
        process.kill()
        return {}
    columns = []
    samples = {}
    for line in output.splitlines():
        parts = line.split()
        if line.startswith("#"):
            if "pid" in parts and not columns:
                columns = parts[1:]
            continue
        if not columns or "pid" not in columns:
            continue
        row = dict(zip(columns, parts))
        if not row.get("pid", "").isdigit() or int(row["pid"]) not in pids:
            continue
        busy = float(row["sm"]) if row.get("sm", "-") != "-" else 0.0
        memory = float(row["fb"]) if row.get("fb", "-") != "-" else 0.0
        entry = samples.setdefault(int(row["pid"]), [0.0, 0, 0.0])
        entry[0] += busy
        entry[1] += 1
        entry[2] = memory
    return {pid: (total / count, memory) for pid, (total, count, memory) in samples.items() if count}


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("secondes", nargs="?", type=float, default=20.0)
    parser.add_argument("--processus", nargs="+", default=PROCESSES,
                        help="noms des processus à mesurer")
    args = parser.parse_args()
    seconds = max(1.0, args.secondes)

    pids = find_pids(args.processus)
    if not pids:
        sys.exit("Aucun processus trouvé : " + ", ".join(args.processus))

    print(f"Mesure pendant {seconds:.0f} s…", flush=True)
    cpu_before = {pid: cpu_seconds(pid) for pid in pids}
    gpu_before = {pid: drm_clients(pid) for pid in pids}
    nvidia = start_nvidia(seconds)
    start = time.monotonic()
    time.sleep(seconds)
    elapsed = time.monotonic() - start
    cpu_after = {}
    gpu_after = {}
    for pid in pids:
        try:
            cpu_after[pid] = cpu_seconds(pid)
            gpu_after[pid] = drm_clients(pid)
        except OSError:
            print(f"{pids[pid]} (pid {pid}) s'est arrêté pendant la mesure.")
    nvidia_data = read_nvidia(nvidia, set(pids))

    for pid, name in sorted(pids.items(), key=lambda item: item[1]):
        if pid not in cpu_after:
            continue
        print(f"\n{name} (pid {pid})")
        print(f"  CPU             {(cpu_after[pid] - cpu_before[pid]) / elapsed * 100:6.1f} % d'un cœur")
        memory = memory_mib(pid)
        if memory is not None:
            print(f"  Mémoire (PSS)   {memory:6.0f} Mio")
        engines = gpu_usage(gpu_before[pid], gpu_after[pid], elapsed)
        for engine, busy in sorted(engines.items()):
            if busy >= 0.05:
                print(f"  GPU {engine:<12}{busy:6.1f} %")
        video = video_memory_mib(gpu_after[pid])
        if video is not None:
            print(f"  Mémoire GPU     {video:6.0f} Mio")
        if pid in nvidia_data:
            print(f"  GPU (NVIDIA)    {nvidia_data[pid][0]:6.1f} %")
            print(f"  Mémoire NVIDIA  {nvidia_data[pid][1]:6.0f} Mio")
        if not gpu_after[pid] and pid not in nvidia_data:
            print("  GPU             pas de compteur disponible")


if __name__ == "__main__":
    main()

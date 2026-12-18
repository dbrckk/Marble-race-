#!/usr/bin/env python3
"""Check one physical-device Economy test series; does not attest its provenance."""
import argparse
import hashlib
import re
import sys
from pathlib import Path
from zipfile import BadZipFile, ZipFile

HEADER = re.compile(
    r"Android (.+?) \| RENDER (\d+x\d+) \| (.+?) \| LAYOUT ([1-3])"
    r" \| ([^|]+?) \| FINISHED \| 30 MARBLES"
)
BUILD_CONTEXT = re.compile(r"BUILD ([0-9a-f]{40}) \| CAMERA "
                           r"(CHASE|DISTANT|OVERHEAD) \| MOTION (STANDARD|REDUCED)")
REVISION_ENTRY = "assets/config/diagnostic-revision.txt"
PHONE = re.compile(r"PHONE (.+?) \| DISPLAY ([1-9]\d*(?:\.\d+)? Hz)")
ROUTE = re.compile(r"ROUTE \| FORK ENTRY [^|]+ \| UPPER MIDSPAN [^|]+ \| RETURN (.+)")
ROW = re.compile(
    r"(\d+) frames \| P95 (\d+)(\+?) ms \| >33\.3 ms \d+\.\d% \| "
    r">50 ms (\d+)/(\d+) \(\d+\.\d%\) \| MAX (\d+\.\d) ms \| "
    r"PHYS (?:—|\d+\.\d ms) \| DRAW (?:—|\d+)( \| BRIEF WINDOW)? \| PROFILE ECONOMY"
)
WINDOWS = ("FIRST 5s", "BRIDGE RETURN ±8 m")
ROUTES = ("VIA UPPER DECK VERIFIED", "VIA MAIN OBSERVED", "MAIN / DROPPED FROM UPPER")
MODE = "MODE ECONOMY | RENDERED ECONOMY | CAP 30 FPS"


def one(lines, starts, pattern):
    candidates = [line for line in lines if line.startswith(starts)]
    if len(candidates) != 1 or not (match := pattern.fullmatch(candidates[0])):
        raise ValueError(f"{starts.strip()}: champ absent, ambigu ou invalide")
    return match.groups()


def inspect(raw, expected_revision):
    lines = raw.strip().splitlines()
    context = one(lines, "Android ", HEADER)
    revision, camera, motion = one(lines, "BUILD ", BUILD_CONTEXT)
    if revision != expected_revision:
        raise ValueError("révision du rapport différente du reçu")
    phone, refresh = one(lines, "PHONE ", PHONE)
    if phone.strip().upper() == "UNKNOWN" or re.search(
        r"emulator|android sdk|sdk[_ ]|goldfish|ranchu|generic|virtual|gphone",
        phone, re.IGNORECASE
    ):
        raise ValueError("modèle inconnu ou émulateur détecté")
    if [line for line in lines if line.startswith("MODE ")] != [MODE]:
        raise ValueError("Économie fixe à 30 FPS requise")
    (route,) = one(lines, "ROUTE ", ROUTE)
    if route not in ROUTES:
        raise ValueError("trajet du retour non vérifié")
    (gaps,) = one(lines, "SAMPLING GAPS ", re.compile(
        r"SAMPLING GAPS (\d+) \| PAUSES ARE EXCLUDED"
    ))
    if int(gaps):
        raise ValueError("échantillonnage interrompu")
    rows = []
    for window in WINDOWS:
        prefix = window + " | "
        n, p95, overflow, stalls, denominator, peak, brief = one(
            lines, prefix, re.compile(re.escape(prefix) + ROW.pattern)
        )
        n, p95, stalls = map(int, (n, p95, stalls))
        if n < 20 or brief or n != int(denominator) or not 1 <= p95 <= 250 \
                or (overflow and p95 != 250) or not 0 <= stalls <= n:
            raise ValueError(f"{window}: mesures trop brèves ou incohérentes")
        rows.append((window, n, p95, bool(overflow), stalls, peak))
    return (*context, phone, refresh, route, camera, motion), rows


def verify_apk(path, expected, revision):
    # Never install it: read the embedded revision and verify APK bytes.
    try:
        with ZipFile(path) as artifact:
            for name in ("AndroidManifest.xml", "classes.dex"):
                if not artifact.getinfo(name).file_size:
                    raise ValueError(f"{name} vide")
            if artifact.namelist().count(REVISION_ENTRY) != 1 or (
                    artifact.read(REVISION_ENTRY) != (revision + "\n").encode("ascii")):
                raise ValueError("révision intégrée absente, dupliquée ou différente du reçu")
    except (BadZipFile, KeyError) as error:
        raise ValueError("APK extrait attendu (pas le ZIP d’artefact GitHub)") from error
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    if digest.hexdigest() != expected.lower():
        raise ValueError(f"SHA-256 de l’APK différent du reçu (lu : {digest.hexdigest()})")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--commit", required=True, help="commit SHA-1 du build")
    parser.add_argument("--apk-sha256", required=True, help="SHA-256 de l’APK, pas du ZIP")
    parser.add_argument("--apk", type=Path, help="optionnel : vérifier le fichier APK extrait sur disque")
    parser.add_argument("--cold", nargs=3, type=Path, required=True, metavar="REPORT")
    parser.add_argument("--warm", nargs=3, type=Path, required=True, metavar="REPORT")
    args = parser.parse_args()
    if not re.fullmatch(r"[a-fA-F0-9]{40}", args.commit) or not re.fullmatch(
        r"[a-fA-F0-9]{64}", args.apk_sha256
    ):
        parser.error("attendu : SHA du commit (40 hex) et SHA-256 de l’APK (64 hex)")
    if args.apk is not None:
        try:
            verify_apk(args.apk, args.apk_sha256, args.commit.lower())
        except (OSError, ValueError) as error:
            print(f"IDENTITÉ APK NON VÉRIFIÉE : {error}", file=sys.stderr)
            return 2
        print("APK sur disque vérifié ; son installation sur le téléphone reste à attester.")
    print(f"Commit {args.commit} | APK SHA-256 {args.apk_sha256}")
    context = None
    seen = set()
    invalid = failed = False
    for series, paths in (("FROID", args.cold), ("CHAUD ≥15 min", args.warm)):
        for run, path in enumerate(paths, 1):
            try:
                raw = path.read_text(encoding="utf-8-sig").strip()
                if raw in seen:
                    raise ValueError("rapport dupliqué")
                seen.add(raw)
                key, rows = inspect(raw, args.commit.lower())
                if context is None:
                    context = key
                    print("Série : " + " | ".join(context))
                elif key != context:
                    raise ValueError("Android, affichage, tracé, bonus, trajet, caméra ou mouvements différents")
            except (OSError, ValueError) as error:
                print(f"{series} {run} ({path.name}) : À REFAIRE ({error})")
                invalid = True
                continue
            for name, n, p95, overflow, stalls, peak in rows:
                # The game's printed percentage is rounded. Decide from exact counts.
                ok = not overflow and p95 <= 34 and 100 * stalls <= n
                failed |= not ok
                print(f"{series} {run} · {name} : {'OK' if ok else 'HORS SEUIL'} "
                      f"(N={n}, P95={p95}{'+' if overflow else ''} ms, "
                      f">50 ms={stalls}/{n}, max={peak} ms)")
    print("SÉRIE INCOMPLÈTE" if invalid else ("SEUIL NON ATTEINT" if failed else "SEUIL ATTEINT"))
    print("À attester séparément : installation de cet APK, téléphone physique et état thermique.")
    return 2 if invalid else (1 if failed else 0)


if __name__ == "__main__":
    sys.exit(main())

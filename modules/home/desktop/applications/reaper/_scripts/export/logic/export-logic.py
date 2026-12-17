"""Package REAPER stems, tempo, meter and markers in a new Logic bundle."""
import plistlib
import sys
import wave
from pathlib import Path

from logicx import ProjectData, synthesize_track_region_bundle


def export(work):
    manifest = work / "project.tsv"
    destination, length, *rows = manifest.read_text().splitlines()
    destination = Path(destination)
    if destination.exists():
        raise FileExistsError(destination)

    stems = {int(p.stem.removeprefix("stem-")): p for p in work.glob("stem-*.wav")}
    items, names, markers = [], [], []
    tempos, meters = {}, {}
    for row in rows:
        kind, index, value, *rest = row.split("\t")
        index = int(index)
        if kind == "track":
            path = stems.get(index)
            if not path:
                raise ValueError(f"Missing render for {value}. Was rendering cancelled?")
            with wave.open(str(path)) as audio:
                # REAPER rounds custom render bounds to millisecond precision.
                if abs(audio.getnframes() / audio.getframerate() - float(length)) > 0.001:
                    raise ValueError(f"Incomplete render for {value}")
            items.append((len(items) + 1, path, 0))
            names.append(value)
        elif kind == "tempo":
            tempos[index] = float(value)
            meters[index] = tuple(map(int, rest))
        elif kind == "marker":
            markers.append((index, value))

    bundle = work / "Export.logicx"
    synthesize_track_region_bundle(None, None, bundle, items, names=names, verbose=False)
    alt = bundle / "Alternatives" / "000"
    data = alt / "ProjectData"
    project = ProjectData.parse(data.read_bytes())
    project.set_tempo_map(sorted(tempos.items()))
    project.set_meter_map([(tick, *meter) for tick, meter in sorted(meters.items())])
    if markers:
        project.set_markers(markers)
    encoded = project.serialize()
    if ProjectData.parse(encoded).serialize() != encoded:
        raise ValueError("Logic project did not pass binary round-trip validation")
    data.write_bytes(encoded)
    metadata = alt / "MetaData.plist"
    info = plistlib.loads(metadata.read_bytes())
    info["BeatsPerMinute"] = tempos[0]
    metadata.write_bytes(plistlib.dumps(info, fmt=plistlib.FMT_BINARY))

    bundle.rename(destination)
    for path in stems.values():
        path.unlink()
    manifest.unlink()
    work.rmdir()


if __name__ == "__main__":
    try:
        export(Path(sys.argv[1]))
    except Exception as error:
        sys.exit(str(error))

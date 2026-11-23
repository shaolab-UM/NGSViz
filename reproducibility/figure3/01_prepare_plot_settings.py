"""Combine Figure 3 plot styles with coverage files from completed compute manifests."""

import argparse
import json
from pathlib import Path


def prepare(work):
    styles = Path(__file__).resolve().with_name("plot_styles.json")
    panels = json.loads(styles.read_text())
    files = []
    for panel, samples in panels.items():
        out = work / "visualization" / panel
        for index, sample in enumerate(samples, start=1):
            sample_id = sample["sample_id"]
            manifest = work / "compute" / sample_id / "compute_manifest.json"
            result = json.loads(manifest.read_text())
            if result["status"] != "completed" or result["sample_id"] != sample_id:
                raise ValueError(f"Expected completed compute manifest for {sample_id}: {manifest}")
            outputs = result["outputs"]
            coverage, = outputs["coverage_matrices"]
            counts, = outputs["read_count_files"]
            if not all(Path(name).is_file() for name in (coverage, counts)):
                raise ValueError(f"Missing coverage or read-count CSV: {manifest}")
            settings = sample["settings"]
            settings["OutputFile"] = [{"heatmapDataFile": coverage, "readCountFile": counts}]
            settings["output_paras"]["output_path"] = str(out)
            title = settings["run_metadata"]["sample_id"]
            files.append((out / f"{index}_{title}_NGSViz_plotSetting.json", settings))
    (work / "visualization").mkdir()
    for path, settings in files:
        path.parent.mkdir(exist_ok=True)
        path.write_text(json.dumps(settings, indent=2) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work_dir", type=Path)
    try:
        prepare(parser.parse_args().work_dir.resolve())
    except (OSError, ValueError) as error:
        parser.exit(1, f"{error}\n")

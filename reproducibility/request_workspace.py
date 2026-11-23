"""Write one native JSON request per sample and one configuration per genome."""

import json
import shutil
from pathlib import Path

from request_templates import HERE, require_file, resolve_inputs


def write_json(path, value):
    with path.open("x") as output:
        json.dump(value, output, indent=2)
        output.write("\n")


def write_workspace(args, requests):
    work = Path(args.work_dir).resolve()
    benchmark = args.dataset == "benchmark"
    folder = HERE / args.dataset
    request_dir = work / (f"requests_p{args.cores}" if benchmark else "requests")
    java = shutil.which(args.java)
    if not java:
        raise ValueError(f"Java executable not found: {args.java}")
    jar = Path(require_file(args.jar))
    config = {}
    for request in requests:
        genome = request["genome"]
        if genome not in config:
            database = getattr(args, f"db_{genome}")
            if not database:
                raise ValueError(f"Missing --db-{genome}")
            config[genome] = dict(versionNum=dict(version="1.3"), toolParas=dict(
                tool_path=str(jar.parent), tool_name=jar.name, db_path=require_file(database),
                java_path=require_file(java)))
        resolve_inputs(folder, request, args.bam_dir)
        sample = request["sample_id"]
        if benchmark:
            _, _, run, fraction = sample.split("_")
            output = work / "results" / f"p{args.cores}" / "ngsViz" / f"run_{run}" / fraction
        else:
            output = work / "compute" / sample
        request.update(output_dir=str(output), system_config=str(request_dir / f"{genome}_settings.json"))
    request_dir.mkdir(parents=True)
    for genome, settings in config.items():
        write_json(request_dir / f"{genome}_settings.json", settings)
    for index, request in enumerate(requests, start=1):
        write_json(request_dir / f"{index:02d}_{request['sample_id']}.request.json", request)
    return request_dir

"""Write everything Argo CD would apply from this repo into a folder."""

import pathlib
import shutil
import subprocess
import sys

import yaml

out = pathlib.Path(sys.argv[1])
shutil.copytree("cluster", out / "plain", dirs_exist_ok=True)
for value_file in out.glob("plain/*values*/**/*.yaml"):
    value_file.unlink()  # Helm settings, not manifests

apps = [
    doc
    for path in sorted(pathlib.Path("cluster/apps").glob("*.yaml"))
    for doc in yaml.safe_load_all(path.read_text())
    if doc and doc["kind"] == "Application"
]
for app in apps:
    name, spec = app["metadata"]["name"], app["spec"]
    for source in spec.get("sources", []):
        if "chart" not in source:
            continue
        helm = source["helm"]
        values = [arg for f in helm["valueFiles"] for arg in ("-f", f.replace("$values/", ""))]
        rendered = subprocess.run(
            ["helm", "template", helm["releaseName"], source["chart"],
             "--repo", source["repoURL"], "--version", source["targetRevision"],
             "--namespace", spec["destination"]["namespace"], *values],
            check=True, capture_output=True, text=True,
        ).stdout
        (out / f"{name}.yaml").write_text(rendered)

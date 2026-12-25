# Checks which release the add-on picks and that it refuses a wrong download. Needs no Blender.
import hashlib
import importlib.util
import sys
import tempfile
import types
from pathlib import Path

bpy = sys.modules["bpy"] = types.ModuleType("bpy")
bpy.types = types.SimpleNamespace(Operator=object)
bpy.props = types.SimpleNamespace(BoolProperty=lambda **options: None)
spec = importlib.util.spec_from_file_location("update", Path(__file__).with_name("update.py"))
update = importlib.util.module_from_spec(spec)
spec.loader.exec_module(update)


def release(tag, files=("BlenderSafeZones.zip", "BlenderSafeZones.zip.sha256"), **more):
    return {"tag_name": tag, "draft": False, "prerelease": False, "assets": [{"name": name} for name in files], **more}


assert update.newest([]) == "0.0.0"
assert update.newest([release("blender-v1.9.0"), release("blender-v1.10.0"), release("v9.0.0"), release("shotcut-v9.0.0"),
                      release("blender-v2.0.0", files=()), release("blender-v3.0.0", prerelease=True),
                      release("blender-v4.0.0", draft=True), release("blender-v5.0.0/../x")]) == "1.10.0"

target = Path(tempfile.mkdtemp()) / "download.zip"
for checksum, wanted in ("0" * 64, "failed"), (hashlib.sha256(b"zip").hexdigest(), "ready"):
    update.get = lambda url: f"{checksum}  BlenderSafeZones.zip\n".encode() if url.endswith(".sha256") else b"zip"
    update.download(target)
    assert update.state == wanted and target.exists() == (wanted == "ready"), update.error
print("Blender update: passed")

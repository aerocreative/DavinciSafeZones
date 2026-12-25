# SPDX-License-Identifier: GPL-3.0-or-later
# Looks on GitHub for a newer version, asks, then installs it. It sends nothing about you or your
# PC, and only looks while Blender's own Allow Online Access is on.
import hashlib
import json
import re
import threading
import tomllib
import urllib.request
from pathlib import Path

import bpy

REPO = "aerocreative/SafeZonesOverlay"
FILE = "BlenderSafeZones.zip"

state = "new"  # new, looking, none, found, downloading, ready or failed
current = version = ""  # the one you have and the newer one
error = ""


def get(url):
    request = urllib.request.Request(url, headers={"User-Agent": "SafeZonesOverlay"})
    with urllib.request.urlopen(request, timeout=15) as reply:
        if not reply.url.startswith("https://"):
            raise ValueError("The download isn't secure.")
        return reply.read()


def numbers(text):
    return tuple(int(part) for part in text.split("."))


def newest(releases):
    """Leaves out a release that doesn't have its files yet. GitHub takes a while to build them."""
    found = []
    for release in releases:
        tag = re.fullmatch(r"blender-v(\d+\.\d+\.\d+)", release["tag_name"], re.ASCII)
        files = {file["name"] for file in release["assets"]}
        if tag and not release["draft"] and not release["prerelease"] and {FILE, FILE + ".sha256"} <= files:
            found.append(tag[1])
    return max(found, key=numbers, default="0.0.0")


def look():
    global state, current, version
    try:
        current = tomllib.loads((Path(__file__).parent / "blender_manifest.toml").read_text("utf-8"))["version"]
        version = newest(json.loads(get(f"https://api.github.com/repos/{REPO}/releases?per_page=100")))
        state = "found" if numbers(version) > numbers(current) > (0, 0, 0) else "none"
    except Exception:  # offline or GitHub is down, so look again next time
        state = "none"


def download(path):
    global state, error
    try:
        url = f"https://github.com/{REPO}/releases/download/blender-v{version}/{FILE}"
        data = get(url)
        if hashlib.sha256(data).hexdigest() != get(url + ".sha256").decode("utf-8").split()[0]:
            raise ValueError("The download doesn't match its checksum.")
        path.write_bytes(data)
        state = "ready"
    except Exception as problem:
        error = str(problem)
        state = "failed"


def package():
    return __package__


def check():
    """Looks once, when the add-on is first used. Drawing code calls this, so it returns at once."""
    global state
    if state != "new" or not bpy.app.online_access or not package().startswith("bl_ext."):
        return
    state = "looking"
    threading.Thread(target=look, daemon=True).start()
    bpy.app.timers.register(ask, first_interval=0.5, persistent=True)


def ask():
    if state == "looking":
        return 0.5
    if state == "found" and version != bpy.context.preferences.addons[package()].preferences.skip:
        with bpy.context.temp_override(window=bpy.context.window_manager.windows[0]):
            bpy.ops.safe_zones.update("INVOKE_DEFAULT")


def install():
    global state, error
    if state == "downloading":
        return 0.5
    if state == "ready":
        try:
            with bpy.context.temp_override(window=bpy.context.window_manager.windows[0]):
                bpy.ops.extensions.package_install_files(
                    repo=package().split(".")[1], filepath=str(path()), enable_on_install=True)
        except RuntimeError as problem:
            error = str(problem)
            state = "failed"
    for window in bpy.context.window_manager.windows:
        for area in window.screen.areas:
            area.tag_redraw()


def path():
    return Path(bpy.app.tempdir) / FILE


class SAFE_ZONES_OT_update(bpy.types.Operator):
    """Download the newer version from GitHub and install it"""
    bl_idname = "safe_zones.update"
    bl_label = "Update BlenderSafeZones"
    skip: bpy.props.BoolProperty(name="Skip this version", options={"SKIP_SAVE"})

    def invoke(self, context, event):
        return context.window_manager.invoke_props_dialog(self, width=320, confirm_text="Install")

    def draw(self, context):
        self.layout.label(text=f"BlenderSafeZones {version} is out. You have {current}.")
        self.layout.prop(self, "skip")

    def cancel(self, context):
        if self.skip:
            context.preferences.addons[package()].preferences.skip = version

    def execute(self, context):
        global state
        if state not in {"found", "failed"}:
            return {"CANCELLED"}
        state = "downloading"
        threading.Thread(target=download, args=(path(),), daemon=True).start()
        # Installing replaces this add-on, so it can't happen while this button is running.
        bpy.app.timers.register(install, first_interval=0.5, persistent=True)
        return {"FINISHED"}


def draw(layout):
    """The line in the Safe Zones tab."""
    if state in {"found", "failed"}:
        layout.operator("safe_zones.update", text=f"Install {version}")
    if state == "failed":
        layout.label(text=f"Couldn't update: {error}")
    if state == "downloading":
        layout.label(text=f"Installing {version}...")


def unregister():
    for timer in (ask, install):
        # While it installs, the timer is what is running, and it ends by itself.
        if state != "ready" and bpy.app.timers.is_registered(timer):
            bpy.app.timers.unregister(timer)

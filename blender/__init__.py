# SPDX-License-Identifier: GPL-3.0-or-later
# BlenderSafeZones: shows what social apps put on top of a vertical video.
# It draws over the Video Sequencer's preview like Blender's own overlays do, so it is
# never in your scene and can't end up in a render.
import importlib
from pathlib import Path

import bpy
import gpu
import numpy as np
from gpu_extras.presets import draw_texture_2d

from . import update

importlib.reload(update)  # Blender can keep the old one after an update

APPS = ("tiktok", "reels", "shorts")

textures = {}  # app: [(width, texture), ...] from small to large
handler = None


def settings():
    return bpy.context.preferences.addons[__package__].preferences


def load():
    """Copies the ticked pictures to the graphics card. Blender doesn't allow this while it draws."""
    for app in APPS:
        if app in textures or not getattr(settings(), app):
            continue
        image = bpy.data.images.load(str(Path(__file__).parent / f"{app}.png"))
        width, height = image.size
        pixels = np.empty(width * height * 4, dtype=np.float32)
        image.pixels.foreach_get(pixels)
        bpy.data.images.remove(image)
        pixels = pixels.reshape(height, width, 4)
        # Blender blends in linear light, so see-through edges are mixed there too.
        pixels[..., :3] = pixels[..., :3] ** 2.2 * pixels[..., 3:]
        sizes = []
        for _ in range(3):  # shrinking a big picture in one go looks jagged
            height, width = pixels.shape[:2]
            shades = pixels.copy()
            shades[..., :3] **= 1 / 2.2  # Blender's image shader undoes this
            data = gpu.types.Buffer("FLOAT", shades.size, shades.ravel())
            sizes.insert(0, (width, gpu.types.GPUTexture((width, height), format="RGBA16F", data=data)))
            pixels = (pixels[::2, ::2] + pixels[1::2, ::2] + pixels[::2, 1::2] + pixels[1::2, 1::2]) / 4
        textures[app] = sizes
    redraw()


def redraw():
    for window in bpy.context.window_manager.windows:
        for area in window.screen.areas:
            if area.type == "SEQUENCE_EDITOR":
                area.tag_redraw()


def draw():
    context = bpy.context
    space = context.space_data
    if not space.show_overlays or space.display_mode != "IMAGE":
        return
    if textures:
        update.check()
    # Since Blender 5.0 the sequencer can show another scene than the window does.
    render = (getattr(context, "sequencer_scene", None) or context.scene).render
    frame_width = render.resolution_x * render.pixel_aspect_x / render.pixel_aspect_y
    # The picture is centered on 0, 0. In a wider project, use the 9:16 crop in the middle.
    width = min(frame_width, render.resolution_y * 9 / 16)
    height = width * 16 / 9
    to_region = context.region.view2d.view_to_region
    on_screen = to_region(width, 0, clip=False)[0] - to_region(0, 0, clip=False)[0]
    gpu.state.blend_set("ALPHA_PREMULT")
    for app in APPS:
        if getattr(settings(), app) and app in textures:
            sizes = textures[app]
            texture = next((t for w, t in sizes if w >= on_screen), sizes[-1][1])
            draw_texture_2d(texture, (-width / 2, -height / 2), width, height)
    gpu.state.blend_set("NONE")


class SafeZonesPreferences(bpy.types.AddonPreferences):
    bl_idname = __package__
    tiktok: bpy.props.BoolProperty(name="TikTok", update=lambda self, context: load())
    reels: bpy.props.BoolProperty(name="Instagram Reels", update=lambda self, context: load())
    shorts: bpy.props.BoolProperty(name="YouTube Shorts", update=lambda self, context: load())
    skip: bpy.props.StringProperty()  # the newer version you don't want to be asked about

    def draw(self, context):
        self.layout.label(text="Open the Video Sequencer's preview, press N and pick the Safe Zones tab.")
        if not bpy.app.online_access:
            self.layout.label(text="To hear about newer versions, turn on Allow Online Access under System.")


class SEQUENCER_PT_safe_zones(bpy.types.Panel):
    bl_label = "Safe Zones"
    bl_space_type = "SEQUENCE_EDITOR"
    bl_region_type = "UI"
    bl_category = "Safe Zones"

    @classmethod
    def poll(cls, context):
        return context.space_data.view_type != "SEQUENCER"

    def draw(self, context):
        layout = self.layout
        for app in APPS:
            layout.prop(settings(), app)
        if not context.space_data.show_overlays:
            layout.label(text="Turn on Show Overlays to see it.")
        else:
            layout.label(text="This won't show in your render.")
        update.check()
        update.draw(layout)


def register():
    global handler
    bpy.utils.register_class(SafeZonesPreferences)
    bpy.utils.register_class(SEQUENCER_PT_safe_zones)
    bpy.utils.register_class(update.SAFE_ZONES_OT_update)
    handler = bpy.types.SpaceSequenceEditor.draw_handler_add(draw, (), "PREVIEW", "POST_VIEW")
    # Add-ons can't load pictures while Blender starts. Persistent, because opening a project
    # by double-clicking it would cancel the timer.
    bpy.app.timers.register(load, persistent=True)


def unregister():
    if bpy.app.timers.is_registered(load):
        bpy.app.timers.unregister(load)
    bpy.types.SpaceSequenceEditor.draw_handler_remove(handler, "PREVIEW")
    textures.clear()
    update.unregister()
    bpy.utils.unregister_class(update.SAFE_ZONES_OT_update)
    bpy.utils.unregister_class(SEQUENCER_PT_safe_zones)
    bpy.utils.unregister_class(SafeZonesPreferences)
    redraw()

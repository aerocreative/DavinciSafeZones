# BlenderSafeZones

An add-on for Blender's video editor that shows where TikTok, Instagram Reels and YouTube Shorts will cover your vertical video. There are also versions for [DaVinci Resolve](../README.md), [Premiere Pro](../premiere/README.md) and [Shotcut](../shotcut/README.md).

![TikTok, Reels and Shorts](../preview.png)

Blender draws the overlay on top of the Video Sequencer's preview, the same way it draws its own guides. It's never in your scene, so it won't show up in your render.

## Install

You need Blender 4.2 or newer, on Windows or a Mac. It has only been tested in Blender 5.3.1 on Windows.

1. Download `BlenderSafeZones.zip` from the newest [BlenderSafeZones release](https://github.com/aerocreative/SafeZonesOverlay/releases?q=BlenderSafeZones&expanded=true). Don't unzip it.
2. Drag the zip into Blender's window and click **OK**.

If dragging doesn't work, go to **Edit > Preferences > Add-ons**, open the menu in the top right corner and pick **Install from Disk**.

## Use

1. Open the Video Editing workspace and set your resolution to 1080 x 1920.
2. Move your mouse over the preview, press **N** and click the **Safe Zones** tab.
3. Tick the app you're posting to. You can tick more than one.

The overlay follows the picture when you zoom or drag the preview. Blender remembers what you ticked, for every project. If you can't see it, check that **Show Overlays** is on at the top right of the preview.

In a wide project, the overlay sits on the vertical slice in the middle.

## Update or remove

BlenderSafeZones looks on GitHub for a newer version the first time you use it after opening Blender, and asks if you want it. Click **Install** and it updates by itself. Tick **Skip this version** and cancel to stop it from asking until the next one. The check sends nothing about you or your project.

It only looks if **Allow Online Access** is on, under **Edit > Preferences > System**. With that off, or in version 1.0.0, install the newer zip the same way as the first one.

To remove it, go to **Edit > Preferences > Add-ons**, find BlenderSafeZones and pick **Uninstall**.

## The pictures

All versions use the same pictures. The main guide explains [where the positions come from](../README.md#the-pictures) and which ones are estimates. Blender's makers have nothing to do with this project.

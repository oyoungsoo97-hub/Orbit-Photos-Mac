<p align="center"><img src="docs/Icon.png" width="92" alt="Orbit app icon"></p>
<h1 align="center">Orbit for Mac</h1>
<p align="center"><strong>Find duplicate photos. Compare the almost identical ones. See your library as a 3D globe.</strong></p>
<p align="center"><a href="https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac/releases/download/v1.4.0/Orbit-Mac-1.4.zip"><strong>Download Orbit 1.4 for Mac</strong></a> · <a href="https://oyoungsoo97-hub.github.io/Orbit-Photos-Mac/">Watch the 13-second demo</a> · <a href="README.de.md">Deutsch</a> · <a href="README.ko.md">한국어</a></p>

[![A globe assembled from a mosaic of sample photos in Orbit](docs/Globe.png)](https://oyoungsoo97-hub.github.io/Orbit-Photos-Mac/)

Orbit is a native macOS photo organizer for **Apple Photos and Finder folders**. It finds duplicates and similar shots on your Mac, shows which photo it would keep and explains why. You can save the results as albums or copies. **Orbit never deletes or moves your originals.**

**macOS 14+** · Apple Silicon & Intel · English by default · Deutsch · 한국어 · No account or AI subscription

## Try it without giving access to Photos

1. Download the [Mac ZIP](https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac/releases/download/v1.4.0/Orbit-Mac-1.4.zip), unzip it and put **Orbit.app** in Applications. You can compare the ZIP with the [published SHA-256 checksum](https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac/releases/download/v1.4.0/SHA256SUMS.txt).
2. Orbit opens with **19 sample photos**. Click **Play Results** to see a globe break into category planets. Drag to rotate, scroll to zoom, or click a planet to explore. Positions are artistic, independent of GPS.
3. Open **Cleanup Review** to compare a pair. Orbit explains its pick using clues such as favorites, resolution and sharpness. Change the selection in **Duplicates & Similar**.
4. To change the interface, use the language buttons at the bottom of the sidebar or the **Language** menu. Orbit remembers your choice.

> The public build is ad hoc signed and has no Apple Developer ID notarization. macOS may block it. See [Apple’s guidance](https://support.apple.com/102445) or build from source below.

## Pick the scan that fits

Choose **Connect Photos** for an album and date range, or **Choose Folder** for files and their subfolders. Start with one album if you have a large library.

| | Full Scan · default | Quick Duplicates |
| --- | --- | --- |
| Best for | Choosing between shots of the same moment | Looking for identical still images |
| What it checks | Eight categories, faces, screenshot text, exposure, sharpness and visual similarity | Dimensions and thumbnails in Photos, or file sizes in folders, then byte count and SHA-256 of candidate still images |
| What you see | All readable photos, review reasons and matching groups | Verified matches only. Different thumbnails or inaccessible files can hide duplicates |

![Live scan with a dog photo, category totals, reasons and current progress](docs/Scan.png)

**An identical still image can have different album memberships, notes, edits or Live Photo video.** Review the original before deciding. Orbit flags favorites, RAW files, documents and other sensitive items for extra care. Quality warnings and old screenshots alone never trigger automatic selection.

## Privacy and saving

- Vision runs on your Mac. Orbit sends no photos to an external AI service. iCloud downloads start off. Your cloud storage provider may still fetch files when you open a synced folder.
- To speed up repeat scans, a local index keeps categories, feature vectors, file comparison data and some filenames. It excludes original photos, thumbnails, full paths, coordinates and recognized text. Disable reuse or choose **Clear History** from Help or the Photos picker.
- **Create Albums** requires full Photos access and may sync through iCloud. **Copy Photos** uses additional disk space. Grouping by date and place puts approximate coordinates in names. Save choices before closing or loading a new collection.

## Reproduce the checks

Use a Mac with Swift and the macOS SDK from Xcode or Command Line Tools.

```sh
git clone https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac.git
cd Orbit-Photos-Mac
bash build.command
bash Tools/check.command
```

The build produces `Build/Orbit.app`. The test suite creates local fixtures from sample images, checks duplicate safeguards, cancellation, cache reuse across languages and exports, and renders sample dashboards. It does not open your Photos library. A separate 97,000-item test measures **matching precomputed vectors only**. It is not a full-library timing estimate.

## Help improve Orbit

[Report a bug](https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac/issues/new?template=bug.yml) or [suggest a change](https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac/issues/new?template=idea.yml). For slow scans, share your Mac model, memory, photo count, source, scan mode and whether the cache was warm. Please omit private photos, filenames and location data.

If Orbit helped you choose a keeper, star the project or share the [demo](https://oyoungsoo97-hub.github.io/Orbit-Photos-Mac/) with another Mac photographer.

Built with SwiftUI, PhotoKit, Vision and Metal. Land data from [Natural Earth](https://www.naturalearthdata.com/downloads/110m-physical-vectors/). Sample images generated with OpenAI image generation.

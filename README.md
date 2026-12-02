h1 align="center">ObliqueFit</h1>

<p align="center">
  A MATLAB App for generating synthetic oblique perspective images from LAS/LAZ point clouds, with GeoTIFF and XYZ export.
</p>

<p align="center">
  <img alt="MATLAB" src="https://img.shields.io/badge/MATLAB-R2020b%2B-blue">
  <img alt="License" src="https://img.shields.io/badge/license-MIT-green">
  <a href="https://doi.org/10.5281/zenodo.20458859"><img alt="DOI" src="https://zenodo.org/badge/DOI/10.5281/zenodo.20458859.svg"></a>
</p>

---

## Table of Contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [Output Files](#output-files)
- [Changelog](#changelog)
- [Authors](#authors)
- [Citation](#citation)
- [Documentation](#documentation)
- [License](#license)

---

## Features

- Load any LAS / LAZ point cloud
- Configure the camera with azimuth, elevation, roll, distance and FOV
- Quick presets: **Nadir**, **45° Oblique**, **Low-angle**, **North-facing 30°**
- Interactive 3D point cloud viewer with snap-to-camera
- Computes and displays the **dip** and **dip direction** of the image plane
- Exports:
  - Synthetic RGB perspective image (`.tif`, `.png`)
  - 6-band float TIFF (RGB + XYZ, for photogrammetry pipelines)
  - Depth image (visual `.png` + float `.tif`)
  - XYZ coordinate text file (`.txt`)
  - GeoTIFF with EPSG CRS (requires Mapping Toolbox)

---

## Requirements

| Toolbox | Purpose |
|---|---|
| Lidar Toolbox | `lasFileReader`, `readPointCloud` |
| Mapping Toolbox | `geotiffwrite`, `maprefcells` (Tab 3 GeoTIFF only) |

> MATLAB R2020b or later is recommended.

---

## Installation

1. Clone or download this repository.
2. Add the folder to your MATLAB path:

   ```matlab
   addpath('/path/to/ObliqueFit');
   ```

3. Launch the app:

   ```matlab
   app = ObliqueFitApp();
   ```

---

## Usage

### Tab 1: Input & Camera

1. Click **Browse…** to select a `.las` or `.laz` file.
2. Optionally set an output folder (defaults to the same folder as the input).
3. Choose a **Quick preset** or set the camera parameters manually:

   | Parameter | Description |
   |---|---|
   | Azimuth | Horizontal rotation (0 = North, 90 = West, counter-clockwise) |
   | Elevation | Vertical angle (−90 = straight down, 0 = horizontal) |
   | Roll | Camera roll |
   | Distance | Camera distance from the point cloud centre (metres) |
   | Height offset | Extra vertical offset (metres) |
   | FOV | Field of view (degrees) |
   | Point size | Display size in the 3D viewer |
   | Image width / height | Output image resolution (pixels) |

4. Press **▶ Run**.
5. The dip and dip direction of the image plane are shown at the bottom of Tab 1.

### Tab 2: Point Cloud Viewer

- Rotate and zoom the interactive 3D scatter view.
- Press **Snap current view → camera parameters** to copy the current viewpoint back to Tab 1, then re-run for an exact match.

### Tab 3: Output & Export

- Previews the synthetic RGB image and depth map.
- Enter your EPSG code and click **Export GeoTIFF** (Mapping Toolbox required).
- Click **Export XYZ** to re-export the coordinate text file.

---

## Output Files

| File | Description |
|---|---|
| `*_synthetic_perspective_rgb.tif` | Synthetic RGB image |
| `*_synthetic_perspective_rgbxyz.tif` | 6-band float TIFF (R G B X Y Z) |
| `*_synthetic_perspective_depth.png` | Depth image (visualisation) |
| `*_synthetic_perspective_depth.tif` | Depth image (visualisation, TIFF) |
| `*_synthetic_perspective_depth_real.tif` | Depth image (float32, metric Z) |
| `*_synthetic_perspective_xyz.txt` | XYZ coordinates of projected points |
| `*_georeferenced.tif` | GeoTIFF (when exported from Tab 3) |

---

## Changelog

### v1.0.1

- **Fix:** Dip / Dip Direction label now updates immediately after Run (added `drawnow` after label set).
- **Fix:** Tab 3 RGB and depth previews now match Tab 2 orientation: a single consistent `flipud` is applied once at image build time, with no double-flip.
- **Fix:** `app.rgb_img` stores the correctly oriented image so GeoTIFF export matches the display.
- **Fix:** After Run the app switches to Tab 3 (output previews) so the user sees results immediately; the Tab 1 dip label is updated before the switch.

### v1.0.0

- Initial release.

---

## Authors

| Name | Affiliation | Contact |
|---|---|---|
| Maryam Esmaeili (corresponding) | Dept. of Earth Sciences, University of Florence, Italy | [maryam.esmaeili@unifi.it](mailto:maryam.esmaeili@unifi.it) |
| Giovanni Gigli | Dept. of Earth Sciences, University of Florence, Italy | [giovanni.gigli@unifi.it](mailto:giovanni.gigli@unifi.it) |
| Steven Micklethwaite | WH Bryan Mining & Geology Research Centre, Sustainable Minerals Institute, University of Queensland, Australia | [s.micklethwaite@uq.edu.au](mailto:s.micklethwaite@uq.edu.au) |

---

## Citation

If you use ObliqueFit in your research, publications, or presentations, please cite it. A `CITATION.cff` file is included in this repository, and GitHub displays a **Cite this repository** button in the right-hand panel. Citation helps support further development and makes your research reproducible.

The archived release (v1.0.1) is available on Zenodo: [![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.20458859.svg)](https://doi.org/10.5281/zenodo.20458859)

```bibtex
@software{esmaeili_obliquefit_2026,
  author    = {Esmaeili, Maryam and Gigli, Giovanni and Micklethwaite, Steven},
  title     = {ObliqueFit: ObliqueFit App, Version 1.0.1},
  year      = {2026},
  publisher = {Zenodo},
  version   = {v1.0.1},
  doi       = {10.5281/zenodo.20458859},
  url       = {https://doi.org/10.5281/zenodo.20458859}
}
```

---

## Documentation

A detailed **User Manual** is included in this repository, covering the full workflow, parameter reference, and output descriptions.

---

## License

MIT. See [LICENSE](LICENSE).

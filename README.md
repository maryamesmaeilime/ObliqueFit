ObliqueFit
ObliqueFit is a MATLAB App for generating synthetic oblique perspective images from LAS/LAZ point cloud files, with GeoTIFF and XYZ export.
![MATLAB](https://img.shields.io/badge/MATLAB-R2020b%2B-blue)
![License](https://img.shields.io/badge/license-MIT-green)
---
Features
Load any LAS / LAZ point cloud
Configure camera with azimuth, elevation, roll, distance, FOV
Quick presets: Nadir, 45° Oblique, Low-angle, North-facing 30°
Interactive 3-D point cloud viewer with snap-to-camera
Computes and displays dip & dip direction of the image plane
Exports:
Synthetic RGB perspective image (`.tif`, `.png`)
6-band float TIFF (RGB + XYZ, for photogrammetry pipelines)
Depth image (visual `.png` + float `.tif`)
XYZ coordinate text file (`.txt`)
GeoTIFF with EPSG CRS (requires Mapping Toolbox)
---
Requirements
Toolbox	Purpose
Lidar Toolbox	`lasFileReader`, `readPointCloud`
Mapping Toolbox	`geotiffwrite`, `maprefcells` (Tab 3 GeoTIFF only)
MATLAB R2020b or later recommended.
---
Installation
Clone or download this repository
Add the folder to your MATLAB path:
```matlab
   addpath('/path/to/ObliqueFit');
   ```
Launch the app:
```matlab
   app = ObliqueFitApp();
   ```
---
Usage
Tab 1 — Input & Camera
Click Browse… to select a `.las` or `.laz` file
Optionally set an output folder (defaults to same folder as input)
Choose a Quick preset or set camera parameters manually:
Azimuth — horizontal rotation (0 = North, 90 = West, counter-clockwise)
Elevation — vertical angle (−90 = straight down, 0 = horizontal)
Roll — camera roll
Distance — camera distance from point cloud centre (metres)
Height offset — extra vertical offset (metres)
FOV — field of view (degrees)
Point size — display size in the 3-D viewer
Image width / height — output image resolution (pixels)
Press ▶ Run
Dip and dip direction of the image plane are shown at the bottom of Tab 1
Tab 2 — Point Cloud Viewer
Rotate and zoom the interactive 3-D scatter view
Press Snap current view → camera parameters to copy the current viewpoint back to Tab 1, then re-run for an exact match
Tab 3 — Output & Export
Previews the synthetic RGB image and depth map
Enter your EPSG code and click Export GeoTIFF (Mapping Toolbox required)
Click Export XYZ to re-export the coordinate text file
---
Output Files
File	Description
`*_synthetic_perspective_rgb.tif`	Synthetic RGB image
`*_synthetic_perspective_rgbxyz.tif`	6-band float TIFF (R G B X Y Z)
`*_synthetic_perspective_depth.png`	Depth image (visualisation)
`*_synthetic_perspective_depth.tif`	Depth image (visualisation, TIFF)
`*_synthetic_perspective_depth_real.tif`	Depth image (float32, metric Z)
`*_synthetic_perspective_xyz.txt`	XYZ coordinates of projected points
`*_georeferenced.tif`	GeoTIFF (when exported from Tab 3)
---
Changelog
v1.0.1
Fix: Dip / Dip Direction label now updates immediately after Run (added `drawnow` after label set)
Fix: Tab 3 RGB and depth previews now match Tab 2 orientation — single consistent `flipud` applied once at image build time; no double-flip
Fix: `app.rgb_img` stores the correctly oriented image so GeoTIFF export matches the display
Fix: After Run the app switches to Tab 3 (output previews) so the user sees results immediately; Tab 1 dip label is updated before the switch
v1.0.0
Initial release
---
Authors
Name	Affiliation	Contact
Maryam Esmaeili (corresponding)	Dept. of Earth Sciences, University of Florence, Italy	maryam.esmaeili@unifi.it
Giovanni Gigli	Dept. of Earth Sciences, University of Florence, Italy	giovanni.gigli@unifi.it
Steven Micklethwaite	WH Bryan Mining & Geology Research Centre, Sustainable Minerals Institute, University of Queensland, Australia	s.micklethwaite@uq.edu.au
---
Citation
If you use ObliqueFit in your research, publications, or presentations, please cite it. A `CITATION.cff` file is included in this repository — GitHub displays a "Cite this repository" button on the right-hand panel. Citation helps support further development and makes your research reproducible.
---
Documentation
A detailed User Manual is included in this repository, covering the full workflow, parameter reference, and output descriptions.
---
License
MIT — see LICENSE

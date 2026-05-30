%% 
classdef ObliqueFitApp < matlab.apps.AppBase
% ObliqueFitApp  Full App Designer app for oblique LAS/LAZ perspective rendering.
%
% USAGE:
%   app = ObliqueFitApp();   % launch the app
%
% REQUIREMENTS:
%   - MATLAB R2020b or later
%   - Lidar Toolbox          (lasFileReader, readPointCloud)
%   - Mapping Toolbox        (geotiffwrite, maprefcells) -- Tab 3 GeoTIFF only
%
% TABS:
%   Tab 1 - Input & Camera  : file/folder selection, presets, camera params, Run
%   Tab 2 - Point Cloud Viewer : embedded 3-D scatter, Snap-camera button
%   Tab 3 - Output & Export : RGB/depth previews, GeoTIFF export, XYZ export

    % ----------------------------------------------------------------
    %  UI components (public so App Designer can reference them)
    % ----------------------------------------------------------------
    properties (Access = public)

        UIFigure        matlab.ui.Figure

        % Tab group
        TabGroup        matlab.ui.container.TabGroup
        Tab1            matlab.ui.container.Tab
        Tab2            matlab.ui.container.Tab
        Tab3            matlab.ui.container.Tab

        % ---- Tab 1 ----
        AppTitleLabel           matlab.ui.control.Label
        VersionLabel            matlab.ui.control.Label

        LASLabel                matlab.ui.control.Label
        LASEditField            matlab.ui.control.EditField
        LASBrowseButton         matlab.ui.control.Button

        OutFolderLabel          matlab.ui.control.Label
        OutFolderEditField      matlab.ui.control.EditField
        OutFolderBrowseButton   matlab.ui.control.Button

        PresetLabel             matlab.ui.control.Label
        PresetDropDown          matlab.ui.control.DropDown

        AzimuthLabel    matlab.ui.control.Label
        AzimuthField    matlab.ui.control.NumericEditField
        ElevationLabel  matlab.ui.control.Label
        ElevationField  matlab.ui.control.NumericEditField
        RollLabel       matlab.ui.control.Label
        RollField       matlab.ui.control.NumericEditField
        DistLabel       matlab.ui.control.Label
        DistField       matlab.ui.control.NumericEditField
        HeightLabel     matlab.ui.control.Label
        HeightField     matlab.ui.control.NumericEditField
        FOVLabel        matlab.ui.control.Label
        FOVField        matlab.ui.control.NumericEditField
        PtSizeLabel     matlab.ui.control.Label
        PtSizeField     matlab.ui.control.NumericEditField
        ImgWLabel       matlab.ui.control.Label
        ImgWField       matlab.ui.control.NumericEditField
        ImgHLabel       matlab.ui.control.Label
        ImgHField       matlab.ui.control.NumericEditField

        RunButton       matlab.ui.control.Button
        DipLabel        matlab.ui.control.Label
        StatusTextArea  matlab.ui.control.TextArea

        % ---- Tab 2 ----
        ViewerAxes          matlab.ui.control.UIAxes
        SnapCameraButton    matlab.ui.control.Button
        ViewerInfoLabel     matlab.ui.control.Label

        % ---- Tab 3 ----
        RGBAxes             matlab.ui.control.UIAxes
        DepthAxes           matlab.ui.control.UIAxes
        EPSGLabel           matlab.ui.control.Label
        EPSGField           matlab.ui.control.NumericEditField
        ExportGeoTIFFButton matlab.ui.control.Button
        ExportXYZButton     matlab.ui.control.Button
        ExportLogTextArea   matlab.ui.control.TextArea
    end

    % ----------------------------------------------------------------
    %  Private data
    % ----------------------------------------------------------------
    properties (Access = private)
        persp_rgbxyz    % [H x W x 6] single — set after Run
        rgb_img         % [H x W x 3] uint8  — set after Run (flipped, ready to display/export)
        DipValue    double = 0
        DipDirValue double = 0
        LastLASFile char   = ''
    end

    % ================================================================
    %  CALLBACKS
    % ================================================================
    methods (Access = private)

        % ---- Startup ----
        function startupFcn(app)
            app.log('ObliqueFit ready.');
            app.log('Select a LAS/LAZ file, adjust camera parameters, then press Run.');
        end

        % ---- Browse LAS/LAZ ----
        function LASBrowseButtonPushed(app, ~)
            [fname, fpath] = uigetfile( ...
                {'*.las;*.laz','LAS/LAZ Files (*.las,*.laz)'}, ...
                'Select LAS/LAZ file');
            if isequal(fname, 0), return; end
            app.LASEditField.Value = fullfile(fpath, fname);
            if isempty(strtrim(app.OutFolderEditField.Value))
                app.OutFolderEditField.Value = fpath;
            end
        end

        % ---- Browse output folder ----
        function OutFolderBrowseButtonPushed(app, ~)
            startDir = app.resolveOutputDir();
            selected = uigetdir(startDir, 'Select Output Folder');
            if isequal(selected, 0), return; end
            app.OutFolderEditField.Value = selected;
        end

        % ---- Preset selector ----
        function PresetDropDownValueChanged(app, ~)
            switch app.PresetDropDown.Value
                case 'Nadir (straight down)'
                    set(app.AzimuthField,   'Value',   0);
                    set(app.ElevationField, 'Value', -90);
                    set(app.RollField,      'Value',   0);
                    set(app.FOVField,       'Value',  60);
                case '45° Oblique (default)'
                    set(app.AzimuthField,   'Value',   0);
                    set(app.ElevationField, 'Value', -45);
                    set(app.RollField,      'Value',   0);
                    set(app.FOVField,       'Value',  30);
                case 'Low angle (near-horizontal)'
                    set(app.AzimuthField,   'Value',   0);
                    set(app.ElevationField, 'Value', -10);
                    set(app.RollField,      'Value',   0);
                    set(app.FOVField,       'Value',  60);
                case 'North-facing 30°'
                    set(app.AzimuthField,   'Value',   0);
                    set(app.ElevationField, 'Value', -30);
                    set(app.RollField,      'Value',   0);
                    set(app.FOVField,       'Value',  30);
                % 'Custom' — do nothing
            end
        end

        % ================================================================
        %  RUN — main processing
        % ================================================================
        function RunButtonPushed(app, ~)

            % --- Validate inputs ---
            las_file = strtrim(app.LASEditField.Value);
            if isempty(las_file)
                app.log('ERROR: Please select a LAS/LAZ file first.'); return;
            end
            if ~isfile(las_file)
                app.log(['ERROR: File not found: ' las_file]); return;
            end

            azimuth      = app.AzimuthField.Value;
            elevation    = app.ElevationField.Value;
            roll         = app.RollField.Value;
            dist         = app.DistField.Value;
            dz           = app.HeightField.Value;
            fov          = app.FOVField.Value;
            ptsize       = app.PtSizeField.Value;
            image_width  = round(app.ImgWField.Value);
            image_height = round(app.ImgHField.Value);

            outDir = app.resolveOutputDir();
            [~, fname, ~] = fileparts(las_file);
            f_png    = fullfile(outDir, [fname '_perspective_angles.png']);
            f_6tif   = fullfile(outDir, [fname '_synthetic_perspective_rgbxyz.tif']);
            f_rgb    = fullfile(outDir, [fname '_synthetic_perspective_rgb.tif']);
            f_xyz    = fullfile(outDir, [fname '_synthetic_perspective_xyz.txt']);

            [~, las_fname, las_ext] = fileparts(las_file);
            app.RunButton.Enable = 'off';
            app.log('--- Run started ---');
            app.log(['File   : ' las_fname las_ext]);
            app.log(['OutDir : ' app.shortPath(outDir)]);
            drawnow;

            try
                % ---- Read point cloud ----
                app.log('Reading point cloud...');
                lasReader = lasFileReader(las_file);
                ptCloud   = readPointCloud(lasReader);
                xyz = ptCloud.Location;
                if isprop(ptCloud,'Color') && ~isempty(ptCloud.Color)
                    rgb = double(ptCloud.Color) / double(max(ptCloud.Color(:)));
                else
                    rgb = repmat([0.5 0.5 0.5], size(xyz,1), 1);
                end
                app.log(sprintf('  Loaded %d points.', size(xyz,1)));

                % ---- Camera geometry ----
                center   = mean(xyz, 1);
                az_rad   = deg2rad(azimuth);
                el_rad   = deg2rad(elevation);
                roll_rad = deg2rad(roll);

                cam_x = center(1) + dist * cos(el_rad) * sin(az_rad);
                cam_y = center(2) + dist * cos(el_rad) * cos(az_rad);
                cam_z = center(3) + dz  + dist * sin(el_rad);
                camera_pos = [cam_x, cam_y, cam_z];
                look_at    = center;

                view_dir = look_at - camera_pos;
                view_dir = view_dir / norm(view_dir);
                % Build an up vector that is guaranteed independent of view_dir.
                % Start with world-Z; fall back to world-Y when looking straight
                % up or down (view_dir nearly parallel to Z).
                world_up = [0 0 1];
                if abs(dot(view_dir, world_up)) > 0.99
                    world_up = [0 1 0];
                end
                % Project world_up onto the plane perpendicular to view_dir
                up_perp = world_up - dot(world_up, view_dir) * view_dir;
                up_perp = up_perp / norm(up_perp);
                % Apply roll around view_dir
                R_up    = axang2rotm([view_dir, roll_rad]);
                up_vec  = (R_up * up_perp')';

                % ---- Dip / dip direction ----
                z_cam = view_dir;
                n = z_cam;
                if n(3) < 0, n = -n; end
                dip           = acosd(n(3));
                dip_direction = mod(atan2d(n(1), n(2)), 360);
                app.DipValue    = dip;
                app.DipDirValue = dip_direction;

                app.DipLabel.Text = sprintf( ...
                    'Dip: %.2f°     Dip Dir: %.2f°  (0 = North)', ...
                    dip, dip_direction);
                drawnow;

                % ---- Tab 2: embedded 3-D viewer ----
                app.log('Rendering 3-D viewer...');
                ax = app.ViewerAxes;
                cla(ax);
                scatter3(ax, xyz(:,1), xyz(:,2), xyz(:,3), ptsize, rgb, '.');
                axis(ax,'equal'); grid(ax,'on');
                xlabel(ax,'X'); ylabel(ax,'Y'); zlabel(ax,'Z');
                campos(ax, camera_pos);
                camtarget(ax, look_at);
                camup(ax, up_vec);
                camva(ax, fov);
                hold(ax,'on');
                axes_len = max(max(xyz) - min(xyz)) / 10;
                quiver3(ax, center(1),center(2),center(3), axes_len,0,0,'r','LineWidth',2);
                quiver3(ax, center(1),center(2),center(3), 0,axes_len,0,'g','LineWidth',2);
                quiver3(ax, center(1),center(2),center(3), 0,0,axes_len,'b','LineWidth',2);
                hold(ax,'off');
                title(ax, sprintf('Az:%.1f° El:%.1f° Roll:%.1f° FOV:%.1f°', ...
                    azimuth, elevation, roll, fov));
                app.ViewerInfoLabel.Text = sprintf( ...
                    'Camera pos: [%.1f, %.1f, %.1f]   Dist: %.1f m   H offset: %.1f m', ...
                    camera_pos(1), camera_pos(2), camera_pos(3), dist, dz);

                % ---- Synthetic perspective projection ----
                % CRITICAL: derive camera basis from up_vec — the SAME vector
                % used for camup() in Tab 2. This guarantees Tab 3 image
                % orientation is identical to the Tab 2 viewer.
                %
                % Standard pinhole convention:
                %   z_cam = into scene (view_dir)
                %   y_cam = downward in image  (so world-up → top of image)
                %   x_cam = rightward in image
                %
                % up_vec points "up" in the scene (used as camup in Tab 2).
                % In image coords "up" = negative y_cam, so y_cam = -up_vec
                % projected perpendicular to z_cam (up_vec is already perp).
                app.log('Computing synthetic perspective...');
                z_img =  view_dir;                         % into scene
                y_img = -up_vec;                           % down in image = neg of scene-up
                x_img =  cross(y_img, z_img);              % right in image
                x_img =  x_img / norm(x_img);
                % Reorthogonalise y in case of floating point drift
                y_img =  cross(z_img, x_img);
                y_img =  y_img / norm(y_img);
                R = [x_img' y_img' z_img'];

                fov_rad = deg2rad(fov);
                f_len   = 0.5 * image_width / tan(fov_rad / 2);
                K = [f_len 0 image_width/2; 0 f_len image_height/2; 0 0 1];

                xyz_cam  = (R' * (xyz' - camera_pos'))';
                in_front = xyz_cam(:,3) > 0;
                xyz_cam  = xyz_cam(in_front,:);
                rgb_cam  = rgb(in_front,:);
                xyz_orig = xyz(in_front,:);

                uv = (K * xyz_cam')';
                uv = uv(:,1:2) ./ uv(:,3);
                u = round(uv(:,1));
                v = round(uv(:,2));
                valid = u>=1 & u<=image_width & v>=1 & v<=image_height;
                u = u(valid); v = v(valid);
                rgb_valid = rgb_cam(valid,:);
                xyz_valid = xyz_orig(valid,:);

                img_idx = sub2ind([image_height, image_width], v, u);
                [unique_idx, ia, ~] = unique(img_idx, 'first');

                persp_local = zeros(image_height, image_width, 6, 'single');
                for k = 1:length(unique_idx)
                    [row, col] = ind2sub([image_height, image_width], unique_idx(k));
                    persp_local(row, col, 1:3) = rgb_valid(ia(k),:);
                    persp_local(row, col, 4:6) = xyz_valid(ia(k),:);
                end
                app.persp_rgbxyz = persp_local;

                % ---- Depth images ----
                % No flipud — the projection already places rows correctly:
                % v increases downward (image convention), matching imshow/imagesc.
                % Flipping would invert the image relative to the 3-D viewer.
                depth_img = persp_local(:,:,6);
                nonzero   = depth_img(depth_img ~= 0);
                minZ = min(nonzero(:));
                maxZ = max(depth_img(:));
                if isempty(minZ), minZ = 0; end
                if maxZ > minZ
                    depth_vis = uint8(255 * (depth_img - minZ) / (maxZ - minZ));
                else
                    depth_vis = uint8(zeros(size(depth_img)));
                end
                imwrite(depth_vis, fullfile(outDir, [fname '_synthetic_perspective_depth.png']));
                imwrite(depth_vis, fullfile(outDir, [fname '_synthetic_perspective_depth.tif']));

                % Float depth TIFF
                depth_file = fullfile(outDir, [fname '_synthetic_perspective_depth_real.tif']);
                t = Tiff(depth_file, 'w');
                tagstruct.ImageLength      = size(depth_img,1);
                tagstruct.ImageWidth       = size(depth_img,2);
                tagstruct.SampleFormat     = Tiff.SampleFormat.IEEEFP;
                tagstruct.Photometric      = Tiff.Photometric.MinIsBlack;
                tagstruct.BitsPerSample    = 32;
                tagstruct.SamplesPerPixel  = 1;
                tagstruct.PlanarConfiguration = Tiff.PlanarConfiguration.Chunky;
                tagstruct.Compression      = Tiff.Compression.None;
                t.setTag(tagstruct);
                t.write(single(depth_img));
                t.close();

                % ---- Write 6-band float TIFF ----
                app.log('Writing 6-band TIFF...');
                t = Tiff(f_6tif, 'w');
                ts.ImageLength         = image_height;
                ts.ImageWidth          = image_width;
                ts.Photometric         = Tiff.Photometric.RGB;
                ts.BitsPerSample       = 32;
                ts.SamplesPerPixel     = 6;
                ts.SampleFormat        = Tiff.SampleFormat.IEEEFP;
                ts.PlanarConfiguration = Tiff.PlanarConfiguration.Chunky;
                ts.Compression         = Tiff.Compression.None;
                ts.ExtraSamples        = [Tiff.ExtraSamples.Unspecified ...
                                          Tiff.ExtraSamples.Unspecified ...
                                          Tiff.ExtraSamples.Unspecified];
                t.setTag(ts); t.write(persp_local); t.close();

                % ---- RGB TIFF ----
                % No flipud — display and file use same raw projection array.
                rgb_local = zeros(image_height, image_width, 3, 'uint8');
                mask = any(persp_local(:,:,4:6), 3);
                for c = 1:3
                    band = persp_local(:,:,c);
                    band(~mask) = 0;
                    rgb_local(:,:,c) = uint8(255 * band);
                end
                imwrite(rgb_local, f_rgb);
                app.rgb_img = rgb_local;   % stored as-is, matches display and export

                % ---- XYZ txt ----
                Xb = persp_local(:,:,4);
                Yb = persp_local(:,:,5);
                Zb = persp_local(:,:,6);
                vm = Zb ~= 0 & ~isnan(Zb);
                XYZ_out = [Xb(vm), Yb(vm), Zb(vm)];
                fid = fopen(f_xyz, 'w');
                fprintf(fid, '%% Synthetic perspective XYZ from: %s\n', las_file);
                fprintf(fid, '%% Dip: %.4f deg\n', dip);
                fprintf(fid, '%% Dip Direction: %.4f deg (0=N)\n', dip_direction);
                fprintf(fid, 'X\tY\tZ\n');
                fprintf(fid, '%.6f\t%.6f\t%.6f\n', XYZ_out');
                fclose(fid);

                % ---- Tab 3 previews — no flipud, raw arrays match projection ----
                imshow(rgb_local, 'Parent', app.RGBAxes);
                title(app.RGBAxes, 'Synthetic RGB');
                imagesc(app.DepthAxes, depth_img);
                axis(app.DepthAxes,'image');
                colorbar(app.DepthAxes);
                title(app.DepthAxes,'Depth (Z band)');

                app.LastLASFile = las_file;

                app.log(sprintf('Done!  Dip: %.2f°   Dip Direction: %.2f°  (0=N)', dip, dip_direction));
                app.log(['  6-TIF: ' app.shortName(f_6tif)]);
                app.log(['  RGB  : ' app.shortName(f_rgb)]);
                app.log(['  XYZ  : ' app.shortName(f_xyz)]);

                % FIX 3: switch to Tab3 (output previews) NOT Tab2
                % This keeps the user flow logical: Run → see outputs
                % Tab1 dip label has already been set + drawnow'd above
                app.TabGroup.SelectedTab = app.Tab3;

            catch ME
                app.log(['ERROR: ' ME.message]);
                disp(ME.getReport);
            end

            app.RunButton.Enable = 'on';
        end % RunButtonPushed

        % ---- Snap camera from viewer to param fields ----
        function SnapCameraButtonPushed(app, ~)
            ax  = app.ViewerAxes;
            cp  = campos(ax);
            ct  = camtarget(ax);
            fov = camva(ax);

            diff_vec = cp - ct;
            d    = norm(diff_vec);
            az   = mod(atan2d(diff_vec(1), diff_vec(2)), 360);
            el   = asind(diff_vec(3) / max(d, 1e-6));

            app.AzimuthField.Value   = az;
            app.ElevationField.Value = el;
            app.DistField.Value      = d;
            app.HeightField.Value    = diff_vec(3);
            app.FOVField.Value       = fov;
            app.PresetDropDown.Value = 'Custom';
            app.log(sprintf('Snapped camera: Az=%.1f° El=%.1f° Dist=%.1f m FOV=%.1f°', ...
                az, el, d, fov));
        end

        % ---- Export proper GeoTIFF ----
        function ExportGeoTIFFButtonPushed(app, ~)
            if isempty(app.persp_rgbxyz)
                app.logExport('ERROR: Run processing first (Tab 1).'); return;
            end
            if ~license('test','map_toolbox')
                app.logExport('ERROR: Mapping Toolbox not available.'); return;
            end

            epsg = round(app.EPSGField.Value);
            if epsg <= 0
                app.logExport('ERROR: Enter a valid EPSG code (e.g. 32754 = WGS84 UTM Zone 54S).');
                return;
            end

            outDir = app.resolveOutputDir();
            [~, fname, ~] = fileparts(app.LastLASFile);
            geo_out = fullfile(outDir, [fname '_georeferenced.tif']);

            try
                Xb = app.persp_rgbxyz(:,:,4);
                Yb = app.persp_rgbxyz(:,:,5);
                mask = any(app.persp_rgbxyz(:,:,4:6), 3);

                Xv = Xb(mask); Yv = Yb(mask);
                x_min = min(Xv); x_max = max(Xv);
                y_min = min(Yv); y_max = max(Yv);
                [H, W, ~] = size(app.persp_rgbxyz);

                cell_size = mean([(x_max-x_min)/W, (y_max-y_min)/H]);

                R = maprefcells( ...
                    [x_min, x_max], ...
                    [y_min, y_max], ...
                    [H, W]);

                % app.rgb_img is already flipped — correct orientation for export
                geotiffwrite(geo_out, app.rgb_img, R, 'CoordRefSysCode', epsg);
                app.logExport(sprintf('GeoTIFF written (EPSG:%d)', epsg));
                app.logExport(['  ' app.shortName(geo_out)]);

            catch ME
                app.logExport(['ERROR: ' ME.message]);
                disp(ME.getReport);
            end
        end

        % ---- Re-export XYZ ----
        function ExportXYZButtonPushed(app, ~)
            if isempty(app.persp_rgbxyz)
                app.logExport('ERROR: Run processing first (Tab 1).'); return;
            end
            outDir = app.resolveOutputDir();
            [~, fname, ~] = fileparts(app.LastLASFile);
            xyz_out = fullfile(outDir, [fname '_xyz_export.txt']);

            Xb = app.persp_rgbxyz(:,:,4);
            Yb = app.persp_rgbxyz(:,:,5);
            Zb = app.persp_rgbxyz(:,:,6);
            vm = Zb ~= 0 & ~isnan(Zb);
            XYZ = [Xb(vm), Yb(vm), Zb(vm)];

            fid = fopen(xyz_out, 'w');
            fprintf(fid, '%% XYZ export  Dip: %.2f  DipDir: %.2f\n', ...
                app.DipValue, app.DipDirValue);
            fprintf(fid, 'X\tY\tZ\n');
            fprintf(fid, '%.6f\t%.6f\t%.6f\n', XYZ');
            fclose(fid);
            app.logExport(['XYZ written: ' app.shortName(xyz_out)]);
        end

    end % private callbacks

    % ================================================================
    %  HELPERS
    % ================================================================
    methods (Access = private)

        function outDir = resolveOutputDir(app)
            outDir = strtrim(app.OutFolderEditField.Value);
            if isempty(outDir)
                if ~isempty(strtrim(app.LASEditField.Value))
                    [outDir,~,~] = fileparts(app.LASEditField.Value);
                else
                    outDir = pwd;
                end
            end
            if ~isfolder(outDir), mkdir(outDir); end
        end

        function log(app, msg)
            prev = app.StatusTextArea.Value;
            if ischar(prev), prev = {prev}; end
            app.StatusTextArea.Value = [prev; {msg}];
            scroll(app.StatusTextArea,'bottom');
            drawnow;
        end

        function logExport(app, msg)
            prev = app.ExportLogTextArea.Value;
            if ischar(prev), prev = {prev}; end
            app.ExportLogTextArea.Value = [prev; {msg}];
            scroll(app.ExportLogTextArea,'bottom');
            drawnow;
        end

        function s = shortName(~, fullp)
            [~, n, e] = fileparts(fullp);
            s = [n e];
        end

        function s = shortPath(~, d)
            parts = strsplit(d, {'/','\'});
            parts = parts(~cellfun(@isempty, parts));
            if numel(parts) <= 2
                s = d;
            else
                s = ['...' filesep strjoin(parts(end-1:end), filesep)];
            end
        end

    end % helpers

    % ================================================================
    %  CREATE COMPONENTS
    % ================================================================
    methods (Access = private)

        function createComponents(app)

            % ---- Main figure ----
            app.UIFigure = uifigure('Visible','off');
            app.UIFigure.Position = [60 60 1100 750];
            app.UIFigure.Name     = 'ObliqueFit  —  LAS/LAZ Perspective Tool';

            % ---- Title strip ----
            app.AppTitleLabel = uilabel(app.UIFigure, ...
                'Position',[15 718 400 26], ...
                'Text','ObliqueFit', ...
                'FontSize',20,'FontWeight','bold', ...
                'FontColor',[0.18 0.60 0.90]);
            app.VersionLabel = uilabel(app.UIFigure, ...
                'Position',[200 722 700 18], ...
                'Text','v1.0.1  |  LAS/LAZ oblique perspective renderer with GeoTIFF export', ...
                'FontSize',9,'FontColor',[0.5 0.5 0.5], ...
                'VerticalAlignment','center');

            % ---- Tab group ----
            app.TabGroup = uitabgroup(app.UIFigure,'Position',[10 8 1080 706]);
            app.Tab1 = uitab(app.TabGroup,'Title',' Input & Camera ');
            app.Tab2 = uitab(app.TabGroup,'Title',' Point Cloud Viewer ');
            app.Tab3 = uitab(app.TabGroup,'Title',' Output & Export ');

            % ============================================================
            %  TAB 1
            % ============================================================
            p = app.Tab1;

            % File row
            uilabel(p,'Position',[12 578 130 22],'Text','LAS / LAZ file:', ...
                'FontWeight','bold');
            app.LASEditField = uieditfield(p,'text','Position',[150 578 230 22], ...
                'Editable','off','Placeholder','No file selected');
            app.LASBrowseButton = uibutton(p,'push','Position',[350 578 80 22], ...
                'Text','Browse...', ...
                'ButtonPushedFcn',@(~,~) app.LASBrowseButtonPushed());

            % Output folder row
            uilabel(p,'Position',[12 548 130 22],'Text','Output folder:', ...
                'FontWeight','bold');
            app.OutFolderEditField = uieditfield(p,'text','Position',[150 548 230 22], ...
                'Editable','off','Placeholder','Same as input file');
            app.OutFolderBrowseButton = uibutton(p,'push','Position',[350 548 80 22], ...
                'Text','Browse...', ...
                'ButtonPushedFcn',@(~,~) app.OutFolderBrowseButtonPushed());

            % Camera params header
            uilabel(p,'Position',[12 518 200 18],'Text','Camera parameters', ...
                'FontWeight','bold','FontSize',11);

            % Preset row
            uilabel(p,'Position',[12 492 110 22],'Text','Quick preset:');
            app.PresetDropDown = uidropdown(p,'Position',[150 492 280 22], ...
                'Items',{'45° Oblique (default)','Nadir (straight down)', ...
                         'Low angle (near-horizontal)','North-facing 30°','Custom'}, ...
                'Value','45° Oblique (default)', ...
                'ValueChangedFcn',@(~,~) app.PresetDropDownValueChanged());

            % Camera param fields
            paramDefs = { ...
                'AzimuthLabel',   'AzimuthField',   'Azimuth / Yaw  (deg, 0=N, 90=W, +CCW):',     0; ...
                'ElevationLabel', 'ElevationField', 'Elevation / Pitch  (deg, 0=horiz):',  -30; ...
                'RollLabel',      'RollField',      'Roll  (deg, 0=level, +CCW):',           0; ...
                'DistLabel',      'DistField',      'Camera distance from center  (m):',    50; ...
                'HeightLabel',    'HeightField',    'Camera height above center  (m):',     20; ...
                'FOVLabel',       'FOVField',       'Field of View  (deg):',                30; ...
                'PtSizeLabel',    'PtSizeField',    'Point size  (display):',                3; ...
                'ImgWLabel',      'ImgWField',      'Output image width  (px):',          1024; ...
                'ImgHLabel',      'ImgHField',      'Output image height  (px):',          768  };

            y0 = 455; dy = 38;
            for k = 1:size(paramDefs,1)
                y = y0 - (k-1)*dy;
                app.(paramDefs{k,1}) = uilabel(p,'Position',[12 y 295 22], ...
                    'Text', paramDefs{k,3});
                app.(paramDefs{k,2}) = uieditfield(p,'numeric', ...
                    'Position',[315 y 110 22], ...
                    'Value', paramDefs{k,4});
            end

            % Run button — bottom of left column
            app.RunButton = uibutton(p,'push','Position',[12 18 200 36], ...
                'Text','▶  Run','FontSize',14,'FontWeight','bold', ...
                'ButtonPushedFcn',@(~,~) app.RunButtonPushed());

            % Dip / Dip Direction panel — left column, above Run button, no overlap with log
            % Left column spans x=12 to x=460; log starts at x=470
            dipPanel = uipanel(p,'Position',[12 62 448 46], ...
                'BackgroundColor',[0.93 0.97 1.0], ...
                'BorderType','line','HighlightColor',[0.18 0.60 0.90]);
            app.DipLabel = uilabel(dipPanel,'Position',[6 4 436 36], ...
                'Text','Dip: --°     Dip Dir: --°  (0=N)', ...
                'FontWeight','bold','FontSize',11, ...
                'FontColor',[0.10 0.35 0.65], ...
                'HorizontalAlignment','center', ...
                'WordWrap','on');

            % Status log — right column, full height, no overlap with left column
            uilabel(p,'Position',[470 648 60 18],'Text','Run log:', ...
                'FontWeight','bold');
            app.StatusTextArea = uitextarea(p,'Position',[470 10 600 632], ...
                'Editable','off','FontSize',9,'Value',{''});

            % ============================================================
            %  TAB 2 — Viewer
            % ============================================================
            p2 = app.Tab2;

            app.ViewerAxes = uiaxes(p2,'Position',[8 48 1060 626]);
            title(app.ViewerAxes,'Run from Tab 1 to populate the viewer');
            xlabel(app.ViewerAxes,'X'); ylabel(app.ViewerAxes,'Y'); zlabel(app.ViewerAxes,'Z');
            grid(app.ViewerAxes,'on');

            app.SnapCameraButton = uibutton(p2,'push', ...
                'Position',[8 10 290 30], ...
                'Text','⟵  Snap current view  →  camera parameters', ...
                'Tooltip','Reads the current 3-D axes camera and writes values back to Tab 1 fields', ...
                'ButtonPushedFcn',@(~,~) app.SnapCameraButtonPushed());

            app.ViewerInfoLabel = uilabel(p2,'Position',[310 12 750 22], ...
                'Text','Rotate / zoom the viewer, then press Snap to capture that viewpoint.');

            % ============================================================
            %  TAB 3 — Output & Export
            % ============================================================
            p3 = app.Tab3;

            uilabel(p3,'Position',[8 660 200 18],'Text','Synthetic RGB', ...
                'FontWeight','bold');
            app.RGBAxes = uiaxes(p3,'Position',[8 370 530 296]);

            uilabel(p3,'Position',[550 660 200 18],'Text','Depth (Z band)', ...
                'FontWeight','bold');
            app.DepthAxes = uiaxes(p3,'Position',[550 370 520 296]);

            app.EPSGLabel = uilabel(p3,'Position',[8 345 155 22], ...
                'Text','CRS — EPSG code:');
            app.EPSGField = uieditfield(p3,'numeric','Position',[168 345 90 22], ...
                'Value',32754, ...
                'Tooltip','e.g.  32754 = WGS84 / UTM Zone 54S');
            uilabel(p3,'Position',[265 345 280 22],'Text','(e.g. 32754 = WGS84 UTM 54S)', ...
                'FontColor',[0.5 0.5 0.5]);

            app.ExportGeoTIFFButton = uibutton(p3,'push', ...
                'Position',[8 315 170 28], ...
                'Text','Export GeoTIFF', ...
                'ButtonPushedFcn',@(~,~) app.ExportGeoTIFFButtonPushed());

            app.ExportXYZButton = uibutton(p3,'push', ...
                'Position',[190 315 155 28], ...
                'Text','Export XYZ  (.txt)', ...
                'ButtonPushedFcn',@(~,~) app.ExportXYZButtonPushed());

            uilabel(p3,'Position',[8 298 80 18],'Text','Export log:', ...
                'FontWeight','bold');
            app.ExportLogTextArea = uitextarea(p3,'Position',[8 8 1062 286], ...
                'Editable','off','FontSize',9,'Value',{''});

        end % createComponents

    end % component-creation methods

    % ================================================================
    %  CONSTRUCTOR / DESTRUCTOR
    % ================================================================
    methods (Access = public)

        function app = ObliqueFitApp()
            createComponents(app);
            registerApp(app, app.UIFigure);
            runStartupFcn(app, @startupFcn);
            app.UIFigure.Visible = 'on';
            if nargout == 0
                clear app;
            end
        end

        function delete(app)
            delete(app.UIFigure);
        end

    end

end % classdef

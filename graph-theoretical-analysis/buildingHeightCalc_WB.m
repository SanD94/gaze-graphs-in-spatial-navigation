%% --------------------- buildingHeightCalc_WB.m------------------------

% --------------------script written by Jasmin L. Walter-------------------
% -----------------------jawalter@uni-osnabrueck.de------------------------

%   Purpose
%   -------
%   Extracts, cleans and consolidates the 3‑D height information of all
%   buildings in the Westbrook virtual environment.  The script:
%     • Loads the collider list (the canonical set of building names) and a
%       table describing name changes that happened during development.
%     • Imports the raw audit output from Unity (FULL_scene_audit_editor.csv).
%     • Keeps only rows that correspond to real buildings, applies the name
%       changes so that collider names match the collider list, and computes
%       the height of each building above ground (ColHeightaboveGround).
%     • Analyses the agreement between mesh‑based heights (HeightAboveGround,
%       MaxVertexY) and collider‑based heights (ColHeightaboveGround,
%       ColMaxY) by plotting scatter plots and histograms.
%     • Detects duplicate collider entries (e.g. a building split into several
%       parts) and aggregates them by taking the appropriate min/max/mean
%       for each numeric field and concatenating the original source names.
%     • Writes a single CSV file (*buildingHeigthStats.csv*) that contains
%       one row per unique building together with all height metrics.
%
%   Usage
%   -----
%   1. Edit the **adjust the following variables** block to point to the
%      correct directories on your machine (paths to the collider list,
%      the Unity audit CSV, etc.).
%   2. Run the script in MATLAB (R2020b + recommended).  All figures are
%      displayed interactively; the final consolidated table is written to
%      *dataPath*.
%
%   Inputs
%   ------
%   • *building_collider_list.csv*                     – list of all building
%     colliders (column `source_collider_name`).
%   • *list_collider_changes.csv*                     – mapping of outdated
%     collider names to the current `target_collider_name`.
%   • *FULL_scene_audit_editor.csv* (Unity export)    – raw object statistics,
%     including mesh vertices, axis‑aligned bounding box (AABB), oriented
%     bounding box (OBB), ground level, etc.
%
%   Outputs (written to *dataPath*)
%   -------
%   • **buildingHeigthStats.csv** – one row per unique building with the
%     following (selected) columns:
%        `Name`                     – final collider name,
%        `ColMaxY`                  – collider maximum Y,
%        `ColHeightaboveGround`     – collider‑derived height above ground,
%        `HeightAboveGround`        – mesh‑derived height,
%        `MaxVertexY`, `AABB_Y`, … – other raw measurements,
%        `SourceName`               – comma‑separated list of original Unity
%                                     object names that were merged.
%   • Several diagnostic plots (saved only on‑screen):
%        1. Mesh vs. collider height scatter (with 45° reference line).
%        2. MaxVertexY vs. ColMaxY scatter.
%        3. Histograms of height differences and ground‑Y values.
%        4. Histogram of the maximum height differences among duplicated
%           colliders.
%
%   License
%   -------
%   GNU General Public License v3.0 (GPL‑3.0) – see the LICENSE file in the
%   repository.
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

clear all;

%% adjust the following variables: savepath, current folder and participant list!-----------

clistpath = '...\Github\gaze-graphs-in-spatial-navigation\additional_Files\'; % path to the coordinate list location

listname = strcat(clistpath,'building_collider_list.csv');
colliderList = readtable(listname);

changedColliders = readtable(strcat(clistpath, 'list_collider_changes.csv'));

% load raw extracted building data from Unity
dataPath = '...\WestbrookProject\';

dataAll = readtable(strcat(dataPath, 'FULL_scene_audit_editor.csv'));


% filter out buildings 

isBuilding = ismember(dataAll.Name, colliderList.source_collider_name);

data = dataAll(isBuilding, :);

data.SourceName = data.Name;

% rename start to target colliders to match other data 
for indexCC = 1: height(changedColliders)
    
    sourceName = changedColliders.source_collider_name(indexCC);
    
    locData1 = strcmp(sourceName, data.Name);

    data.Name(locData1) = changedColliders.target_collider_name(indexCC);
                        
end

uniqueNames = unique(data.Name);

data.ColHeightaboveGround = data.ColMaxY - data.GroundY;

%% figures
figure(1)

grid on; axis equal; hold on;
% Example scatter plot
scatter(data.HeightAboveGround, data.ColHeightaboveGround, 'filled');
xlabel('HeightAboveGround (Mesh) [m]');
ylabel('ColHeightAboveGround (Collider) [m]');
grid on; axis equal; hold on;

% Compute min and max to cover the range of your data
minVal = min([data.HeightAboveGround; data.ColHeightaboveGround]);
maxVal = max([data.HeightAboveGround; data.ColHeightaboveGround]);

% Add 45-degree reference line (y = x)
plot([minVal maxVal], [minVal maxVal], 'k--', 'LineWidth', 1.5);

hold off;


figure(2)

scatter(data.MaxVertexY, data.ColMaxY, 'filled');

xlabel(' (Mesh) [m]');
ylabel('Colider (Collider) [m]');


diffHeightCalc = data.ColHeightaboveGround - data.HeightAboveGround;

figure(3)

histogram(diffHeightCalc)

[maxHeight, idxMax] = max(diffHeightCalc);

disp(data.Name(idxMax))

[minHeight, idxMin] = min(diffHeightCalc);

disp(data.Name(idxMin))


%------------------------------------------------------------------------------

diffHeightCalcRaw = data.ColMaxY - data.MaxVertexY;

figure(4)

histogram(diffHeightCalcRaw)

[maxHeight, idxMax] = max(diffHeightCalcRaw);

disp(data.Name(idxMax))

[minHeight, idxMin] = min(diffHeightCalcRaw);

disp(data.Name(idxMin))


figure(5)
histogram(data.GroundY)


% Assuming data.Names is a cell array of strings
[uniqueNames, ~, idx] = unique(data.Name);  % idx maps each name to its unique index
counts = histcounts(idx, 1:numel(uniqueNames)+1); % count occurrences of each unique name

% Find which unique names occur more than once
repeatedNames = counts > 1;

% Map this back to the original rows
logicalIndex = repeatedNames(idx);

repeatedData = data(logicalIndex,:);

uniqueData = data(~logicalIndex,:);

uniqueReps = unique(repeatedData.Name);

repsAnalysis = table;
repsAnalysis.Name = uniqueReps;

for i=1:length(uniqueReps)
    currentBuilding = uniqueReps(i);

    loc = strcmp(repeatedData.Name, currentBuilding);
    maxH = max(repeatedData.ColMaxY(loc));
    minH = min(repeatedData.ColMaxY(loc));

    repsAnalysis.MaxDiff(i) = maxH-minH;
    repsAnalysis.NrReps(i) = sum(loc);

    sourceNames = repeatedData.SourceName(loc); % this is usually a cell array of strings
    
    combinedString = strjoin(sourceNames, ', ');
    repsAnalysis.SourceName(i) = {combinedString};


end

figure(10)
histogram(repsAnalysis.MaxDiff)


% combine dimensions of combined objects (e.g. buildings + corresponding
% garage etc.)

% Assume 'data' is your original table
varNames = data.Properties.VariableNames;     % get all column names
varTypes = varfun(@class, data, 'OutputFormat', 'cell');  % get original column types

numRows = height(repsAnalysis);

% Preallocate a cell for the table columns
cols = cell(1, numel(varNames));

for i = 1:numel(varNames)
    switch varTypes{i}
        case {'double','single','int8','int16','int32','int64','uint8','uint16','uint32','uint64'}
            cols{i} = NaN(numRows,1);           % numeric → NaN
        case {'char','string'}
            cols{i} = strings(numRows,1);       % string → empty string
        case 'cell'
            cols{i} = repmat({{}}, numRows,1);  % cell array → empty cell
        otherwise
            % fallback
            cols{i} = repmat({[]}, numRows,1);
    end
end

nonRepData = table(cols{:}, 'VariableNames', varNames);

for ii=1:length(uniqueReps)
    currentBuilding = uniqueReps(ii);

    loc = strcmp(repeatedData.Name, currentBuilding);

    currentData = repeatedData(loc,:);

    for index = 1:length(varNames)

        switch varNames{index}
            case {'Name'}
                nonRepData(ii,index) = currentBuilding;

            case {'WorldPosX',	'WorldPosY','WorldPosZ','LocalPosX','LocalPosY','LocalPosZ','RotX','RotY','RotZ','LocalScaleX','LocalScaleY','LocalScaleZ','LossyScaleX','LossyScaleY','LossyScaleZ', 'InflationFactor',	'GroundY'}
                nonRepData(ii,index) = mean(currentData(:,index));

            case {'ColMinY', 'MinVertexY'}
                nonRepData(ii,index) = min(currentData(:,index));

            case {'ColMaxY', 'ColSizeX',	'ColSizeY',	'ColSizeZ',	'ColMaxHorizontal',	'AABB_X',	'AABB_Y',	'AABB_Z',	'MaxHorizontal_AABB',	'OBB_X',	'OBB_Y',	'OBB_Z',	'MaxHorizontal_OBB','MaxVertexY','HeightAboveGround','ColHeightaboveGround'}
                nonRepData(ii,index) = max(currentData(:,index));

            case {'SourceName'}
                nonRepData(ii,index) = repsAnalysis.SourceName(ii);
        end

    end


end

dataHeight = [uniqueData;nonRepData];

writetable(dataHeight,strcat(dataPath,'buildingHeigthStats.csv'))

% % Extract names
% names = data.Name;
% 
% %% Extract heights
% maxVertexY = data.MaxVertexY;
% aabbHeight = data.AABB_Y;
% obbHeight = data.OBB_Y;
% heightAboveGround = data.HeightAboveGround;
% 
% %% Compute statistics
% nObjects = height(data);
% 
% fprintf('Number of objects: %d\n', nObjects);
% fprintf('Average MaxVertexY height: %.2f\n', mean(maxVertexY));
% fprintf('Average AABB height: %.2f\n', mean(aabbHeight));
% fprintf('Average OBB height: %.2f\n', mean(obbHeight));
% fprintf('Average HeightAboveGround: %.2f\n', mean(heightAboveGround));
% 
% %% Compute differences
% diffAABB = aabbHeight - maxVertexY;
% diffOBB = obbHeight - maxVertexY;
% diffGround = heightAboveGround - maxVertexY;
% 
% %% Plot comparisons
% figure('Name','Building Height Comparison','Color','w');
% hold on;
% 
% scatter(maxVertexY, aabbHeight, 50, 'r', 'filled');
% scatter(maxVertexY, obbHeight, 50, 'b', 'filled');
% scatter(maxVertexY, heightAboveGround, 50, 'g', 'filled');
% 
% xlabel('MaxVertexY (Mesh Height) [m]');
% ylabel('Other Height Measurements [m]');
% legend('AABB Height','OBB Height','Height Above Ground','Location','best');
% title('Comparison of Object Heights by Method');
% grid on; axis equal;
% hold off;
% 
% %% Optional: highlight largest differences
% [~, idxMaxDiffAABB] = max(abs(diffAABB));
% fprintf('Object with largest AABB deviation: %s (diff = %.2f)\n', names{idxMaxDiffAABB}, diffAABB(idxMaxDiffAABB));
% 
% [~, idxMaxDiffOBB] = max(abs(diffOBB));
% fprintf('Object with largest OBB deviation: %s (diff = %.2f)\n', names{idxMaxDiffOBB}, diffOBB(idxMaxDiffOBB));
% 
% [~, idxMaxDiffGround] = max(abs(diffGround));
% fprintf('Object with largest HeightAboveGround deviation: %s (diff = %.2f)\n', names{idxMaxDiffGround}, diffGround(idxMaxDiffGround));
% 
% 


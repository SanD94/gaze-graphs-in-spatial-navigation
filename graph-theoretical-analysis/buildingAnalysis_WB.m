%% --------------------- buildingAnalysis_WB.m------------------------

% --------------------script written by Jasmin L. Walter-------------------
% -----------------------jawalter@uni-osnabrueck.de------------------------

%   Purpose
%   -------
%   Analyses the relationship between building properties (height, visibility,
%   node‑degree centrality) for the Westbrook city dataset and produces a set of
%   publication‑ready scatter plots, summary tables and PDFs. 
%
%   For each building the script combines four data sources:
%     1. **Visibility**            – % of participants that could see the building
%        (loaded from *visibilityNoLandmarkBuildigns.mat*).
%     2. **Node‑degree centrality** – mean degree over all participants
%        (loaded from *Overview_NodeDegree.mat*).
%     3. **Absolute height**       – maximal Y‑coordinate of the 3‑D mesh
%        (from *buildingHeigthStats.csv*).
%     4. **Height above ground**    – vertical distance from ground to roof
%        (also from *buildingHeigthStats.csv*).
%
%   Buildings are split into three groups for visualisation:
%     • **Gaze‑graph landmarks**       – those that appear in the graph‑defined list.
%     • **Designed landmarks**         – task‑relevant landmarks that are *not*
%                                         part of the graph‑defined list.
%     • **All other buildings**        – the remaining structures.
%
%   The script creates five scatter figures (saved as 600 dpi PNGs and, where
%   appropriate, as vector PDFs) and a CSV table that summarises the combined
%   metrics for every building. Creates new plots for modified figure 5 
%   during paper revision 1
%
%   Usage
%   -----
%   1. **Adjust the configuration block** (paths, colour map, etc.) to match
%      your local folder structure.
%   2. Run the script in MATLAB (R2020b or newer recommended).
%   3. The figures are written to *savepath*; the summary table is saved as
%      *buildingStats.csv* in the same folder.
%
%   Inputs
%   ------
%   • *building_collider_list.csv*                – columns:
%        `target_collider_name`,
%        `transformed_collidercenter_x`,
%        `transformed_collidercenter_y`.
%   • *map_natural_white_flipped.png*             – map image (flipped vertically
%        to match MATLAB axis conventions).
%   • *Overview_NodeDegree.mat*                     – variable `overviewNodeDegree`
%        (node‑degree values per building per participant).
%   • *visibilityNoLandmarkBuildigns.mat*          – variable `visL2`
%        (building name, visibility %).
%   • *buildingHeigthStats.csv*                    – columns `Name`,
%        `ColMaxY` (absolute height), `ColHeightaboveGround` (relative height).
%   • *list_gaze_graph_defined_landmarks.csv*      – list of buildings that were
%        identified as landmarks by the gaze‑graph analysis.
%
%   Outputs (written to *savepath*)
%   -------
%   • `<buildingStats>.csv`                     – combined table with
%        visibility, absolute height, relative height and mean node‑degree.
%   • `scatter_visibility_absoluteHeight.png`   – visibility % vs. absolute height.
%   • `scatter_visibility_relativeHeight.png`   – visibility % vs. height above ground.
%   • `scatter_visibility_nodeDegree.png`       – visibility % vs. mean node‑degree.
%   • `scatter_visibility_nodeDegree.pdf`       – same figure as vector PDF.
%   • `nodeDegree_absoluteHeight.png`            – mean node‑degree vs. absolute height.
%   • `nodeDegree_absoluteHeight.pdf`            – same figure as vector PDF.
%   • `scatter_nodeDegree_relativeHeight.png`   – mean node‑degree vs. height above ground.
%   • Five additional histograms (one per numeric column of *buildingStats*)
%        displayed interactively during execution.
%
%   License
%   -------
%   GNU General Public License v3.0 (GPL‑3.0) – see the LICENSE file in the
%   repository.
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

clear all;

%% define paths and load all data overviews----------
savepath = '...\Analysis\landmark_height_visibility\';

% load additioinal files coordinate lists and map
clistpath = '...\Github\gaze-graphs-in-spatial-navigation\additional_Files\'; % path to the coordinate list location

listname = strcat(clistpath,'building_collider_list.csv');
colliderList = readtable(listname);

imagepath = '...\Github\gaze-graphs-in-spatial-navigation\additional_Files\'; % path to the map image location
map = imread (strcat(imagepath,'map_natural_white_flipped.png'));

% load house list with coordinates
listname = strcat(clistpath,'building_collider_list.csv');
colliderList = readtable(listname);



% node degree overview
ndPath = "...\Analysis\NodeDegreeCentrality\";
nodeDegree = load(strcat(ndPath, 'Overview_NodeDegree.mat'));
nodeDegree = nodeDegree.overviewNodeDegree;


% visibility data overview
visPath = "...\Analysis\walkingPaths_triangulation\";

visibility = load(strcat(visPath, 'visibilityNoLandmarkBuildigns.mat'));
visL2 = visibility.visL2;

visL2 = sortrows(visL2, 'houseNames','ascend');


% extracted building height data from Unity project
bhPath = '...\WestbrookProject\';

buildingHeight = readtable(strcat(bhPath, 'buildingHeigthStats.csv'), "ReadVariableNames",true);
buildingHeight = sortrows(buildingHeight,"Name","ascend");

% gaze graph defined landmarks data
landmarks = readtable(strcat(ndPath, 'list_gaze_graph_defined_landmarks.csv'));

isLM = ismember(visL2.houseNames, landmarks.houseNames);

% designed landmarks check
designedLandmarks = {'Castle-TaskBuilding_56', 'Church-TaskBuilding_16', 'Windmill-TaskBuilding_10_1'}; % 'HighSilo-TaskBuilding_49' --> high silo building is already part of the gaze-graph-defined landmark list

isD = ismember(visL2.houseNames, designedLandmarks);

% color selection
color = parula(10);

%% figures

figure(1)

scatter(visL2.VisibilityPer(~isLM), buildingHeight.ColMaxY(~isLM), 40, color(1,:),'filled' );
hold on
scatter(visL2.VisibilityPer(isLM),buildingHeight.ColMaxY(isLM),40, color(7,:),'filled');
scatter(visL2.VisibilityPer(isD),buildingHeight.ColMaxY(isD),40, 'c','*');


xlabel('visibility %')

ylim([0,80])
ylabel('object absolute height')

hold off
ax = gca;
exportgraphics(ax,strcat(savepath,'scatter_visibility_absoluteHeight.png'),'Resolution',600)



%------------------------------
figure(2)

scatter(visL2.VisibilityPer(~isLM), buildingHeight.ColHeightaboveGround(~isLM), 40, color(1,:),'filled');
hold on
scatter( visL2.VisibilityPer(isLM),buildingHeight.ColHeightaboveGround(isLM),40, color(7,:),'filled');
scatter(visL2.VisibilityPer(isD),buildingHeight.ColHeightaboveGround(isD),  40, 'c','*');

hold off

xlabel('visibility %')

ylim([0,80])
ylabel('object height above ground')

ax = gca;
exportgraphics(ax,strcat(savepath,'scatter_visibility_relativeHeight.png'),'Resolution',600)





% node degree analysis and plotting -----------------------------------

nodeDegree.meanND = mean(nodeDegree{:,2:end},2);
nodeDegree_sorted = sortrows(nodeDegree, "houseNames", "ascend");


figure(3)

scatter(nodeDegree_sorted.meanND(~isLM), visL2.VisibilityPer(~isLM), 40, color(1,:),'filled');
hold on
scatter(nodeDegree_sorted.meanND(isLM), visL2.VisibilityPer(isLM),  40, color(7,:),'filled');
scatter(nodeDegree_sorted.meanND(isD), visL2.VisibilityPer(isD),  40, 'c','*');

hold off

ylabel('visibility %')
xlabel("mean node degree")

% set(gcf, 'Position', [100, 100, 600, 600]);  % Position: [left, bottom, width, height]


ax = gca;
set(ax, 'Box', 'on');  % Turn on the box/frame around the plot

exportgraphics(ax,strcat(savepath,'scatter_visibility_nodeDegree.png'),'Resolution',600)

% Set the figure size (if not already set)
set(gcf, 'Position', [100, 100, 600, 600]);  % Customize the size if needed

% Get the current axes (if you haven't already)
ax = gca;

% Export to PDF with a resolution of 600 DPI (for high-quality output)
exportgraphics(ax, strcat(savepath, 'scatter_visibility_nodeDegree.pdf'), 'ContentType', 'vector');

% --------------------------------

figure(4)

scatter(nodeDegree_sorted.meanND(~isLM), buildingHeight.ColMaxY(~isLM), 40, color(1,:),'filled');
hold on
scatter(nodeDegree_sorted.meanND(isLM), buildingHeight.ColMaxY(isLM),40, color(7,:),'filled');
scatter(nodeDegree_sorted.meanND(isD), buildingHeight.ColMaxY(isD),40, 'c','*');

hold off

ylabel('absolute building heigth')
xlabel("mean node degree")


ax = gca;
exportgraphics(ax,strcat(savepath,'nodeDegree_absoluteHeight.png'),'Resolution',600)

% Set the figure size (if not already set)
set(gcf, 'Position', [100, 100, 600, 600]);  % Customize the size if needed
set(ax, 'Box', 'on');  % Turn on the box/frame around the plot

% Get the current axes (if you haven't already)
ax = gca;

% Export to PDF with a resolution of 600 DPI (for high-quality output)
exportgraphics(ax, strcat(savepath, 'nodeDegree_absoluteHeight.pdf'), 'ContentType', 'vector');

%-------------------------------------------------
figure(5)

scatter(nodeDegree_sorted.meanND(~isLM), buildingHeight.ColHeightaboveGround(~isLM), 40, color(1,:),'filled');
hold on
scatter(nodeDegree_sorted.meanND(isLM), buildingHeight.ColHeightaboveGround(isLM), 40, color(7,:),'filled');
scatter(nodeDegree_sorted.meanND(isD), buildingHeight.ColHeightaboveGround(isD), 40, 'c','*');
hold off

ylabel('building heigth above ground')
xlabel("mean node degree")

ax = gca;
exportgraphics(ax,strcat(savepath,'scatter_nodeDegree_relativeHeight.png'),'Resolution',600)


%% table

buildingStats = table;

buildingStats.name = visL2.houseNames;
buildingStats.visibilityPer = visL2.VisibilityPer;
buildingStats.absoluteHeight = buildingHeight.ColMaxY;
buildingStats.relativeHeight = buildingHeight.ColHeightaboveGround;
buildingStats.meanND = nodeDegree_sorted.meanND;


writetable(buildingStats,strcat(savepath, 'buildingStats.csv'));

% stats print out
disp("landmark stats----------")
disp("visibility, abs. height, relt. height, meanND")
mean(buildingStats{isLM,2:end})
std(buildingStats{isLM,2:end})

disp("designed landmark stats----------")
disp("visibility, abs. height, relt. height, meanND")
mean(buildingStats{isD,2:end})
std(buildingStats{isD,2:end})


disp("all other buildings----------")
disp("visibility, abs. height, relt. height, meanND")
other = ~(isLM | isD);
mean(buildingStats{other,2:end})
std(buildingStats{other,2:end})


%% histograms

for i=2:width(buildingStats)
    figure()
    histogram(buildingStats{:,i})
end

disp('done')




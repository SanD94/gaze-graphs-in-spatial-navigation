%% ------------------- plotDiameterExtremes_WB.m-----------------------------------

% --------------------script written by Jasmin L. Walter-------------------
% -----------------------jawalter@uni-osnabrueck.de------------------------


%   Purpose
%   -------
%   Visualises the *graph diameter* (i.e. the longest shortest‑path) for two
%   selected participants and a second shortest path for a user‑defined node pair.
%   The script overlays the full gaze‑graph, the diameter path and the
%   additional pair on the Westbrook‑city map, colours each element
%   distinctly and exports a 600 dpi PNG (and optionally a .fig file).
%   for Figure 10 in the paper
%
%   Usage
%   -----
%   1. Adjust the configuration variables in the "adjust the following
%      variables" section:
%        • **savepath** – directory where the visualisations are written.
%        • **imagepath** – location of the map image (flipped to match MATLAB
%          axis conventions).
%        • **clistpath** – location of *building_collider_list.csv* (building
%          names ↔ map coordinates).
%        • **PartList** – cell array with the participant IDs you want to
%          visualise.
%        • **nodecolor** – colormap used for the highlighted paths.
%   2. (Optional) For each participant, define the node pair that realises
%      the graph diameter (`diameterPair`) and any additional pair you wish
%      to highlight (`pair2`).
%   3. Run the script in MATLAB.  The map is displayed, the edges/nodes are
%      drawn, and the resulting figure is saved automatically.
%
%   Inputs
%   ------
%   • **<ParticipantID>_Graph_WB.mat** – MATLAB graph object saved from the
%     preprocessing pipeline (variable name inside the file: `graphy`).
%   • **map_natural_white_flipped.png** – map image that corresponds to the
%     coordinate system used for the building colliders (stored in
%     `additional_Files/`).
%   • **building_collider_list.csv** – CSV containing at least the columns
%     `target_collider_name`, `transformed_collidercenter_x`,
%     `transformed_collidercenter_y`.  Provides the (x,y) coordinates for
%     every building/node.
%
%   Outputs (to *savepath*)
%   -----------------------
%   • **<ParticipantID>_diameterGraphVisualization_600dpi.png** – high‑resolution
%     PNG visualising the full graph, the diameter path and the second pair.
%   • (commented out) **<ParticipantID>_diameterGraphVisualization.fig** – MATLAB
%     figure file that can be reopened for further editing.
%
% License: GNU General Public License v3.0 (GPL-3.0) (see LICENSE)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%



clear all;


%% adjust the following variables: 
% savepath, imagepath, clistpath, current folder and participant list!-----

savepath = '...\Analysis\diameterExtremesPlots\';
imagepath = '...\Github\gaze-graphs-in-spatial-navigation\additional_Files\'; % path to the map image location
clistpath = '...\Github\gaze-graphs-in-spatial-navigation\additional_Files\'; % path to the coordinate list location

cd '...\Pre-processsing_pipeline\graphs\';


% selected participants for visualization
PartList =  {1023 1057};

% can be also adjusted to change the color map for the node degree
% visualization
nodecolor = parula; % colormap parula

%--------------------------------------------------------------------------

Number = length(PartList);
noFilePartList = [];
countMissingPart = 0;


% load map
% !!! Note: the map matches the default coordinate system in python only
% Matlab uses a different coordinate system, therefore, the map needs to be
% flipped on the vertical axis for the coordniates to be correct in Matlab
% plots. Before saving, the image then needs to be flipped back!
% there are more complicated transformations of the coordinates possible,
% but this is the easiest workaround to receive a correct map visualization
% plot!!!

% map = imread (strcat(imagepath,'map_white_flipped.png'));
map = imread (strcat(imagepath,'map_natural_white_flipped.png'));

% load house list with coordinates

listname = strcat(clistpath,'building_collider_list.csv');
colliderList = readtable(listname);

[uhouses,loc1,loc2] = unique(colliderList.target_collider_name);

houseList = colliderList(loc1,:);


%%

currentPart = 1057;

file = strcat(num2str(currentPart),'_Graph_WB.mat');


% load graph      
graphy = load(file);
graphy= graphy.graphy;

 % get diameter
distanceM = distances(graphy);
checkInf = isinf(distanceM);
distanceM(checkInf) = 0;

diameter = max(max(distanceM));

nodeNamesOrdered = graphy.Nodes.Name;   % column vector, length = nNodes

n = numel(nodeNamesOrdered);              % number of nodes
% Create all combinations of row/col indices
[iIdx, jIdx] = ndgrid(1:n, 1:n);           % each is n‑by‑n

% Flatten to column vectors
iIdx = iIdx(:);    % 1 … n repeated n times
jIdx = jIdx(:);    % 1,2,…,n repeated for each i

% Extract the distance for each pair from D
pairDist = distanceM(sub2ind(size(distanceM), iIdx, jIdx));   % also n^2‑by‑1

% (Optional) Remove the diagonal (distance from a node to itself = 0)
keepUpper = iIdx < jIdx;                  % true → desired pair
iIdx   = iIdx(keepUpper);
jIdx   = jIdx(keepUpper);
pairDist = pairDist(keepUpper);


Node_i = nodeNamesOrdered(iIdx);
Node_j = nodeNamesOrdered(jIdx);

pairTable = table(Node_i, Node_j, pairDist, ...
    'VariableNames', {'Node_i','Node_j','ShortestPathLength'});
        

diameterPairs = pairTable(pairTable.ShortestPathLength == diameter, :);

 

%% participant 1057 settings

diameterPair = {'Building_193','Building_81'}; % diameter of participant 1057

pair2 = {'Castle-TaskBuilding_56', 'Building_136'};


%% participant 1023 
% commented out while working on plotting the other participant
% diameterPair = {'Building_193','Building_61'}; % diameter of participant 1023
% pair2 = {'Castle-TaskBuilding_56', 'Building_136'};


%% calculate shortest path infor for all pairs
% diameter

% the shortest path
[diameterNodes, diameter] = shortestpath(graphy,  diameterPair(1),  diameterPair(2));

diameterEdges = [diameterNodes(1:end-1)',diameterNodes(2:end)'];
disp("diameter pair shortest path")
disp(diameter)

% pair 2

% the shortest path
[pair2Nodes, pair2ShortestPath] = shortestpath(graphy,  pair2(1),  pair2(2));

pair2Edges = [pair2Nodes(1:end-1)',pair2Nodes(2:end)'];
disp("pair 2 shortest path")
disp(pair2ShortestPath)


% full graph edges and nodes
allNodes = graphy.Nodes.Name;
edgeTable = graphy.Edges;
allEdges = edgeTable.EndNodes;

% color selection
colors = parula(12);

%% plot figure

figure(1)                                 
imshow(map);                              
alpha(0.3);                               
hold on;


% normal graph
plotEdges(allEdges, 'k', 0.1, houseList)
plotNodes(allNodes, 'k', 15, houseList)

% diameter
plotEdges(diameterEdges, colors(6,:), 1, houseList)
plotNodes(diameterNodes, colors(6,:), 25, houseList)

% pair2
plotEdges(pair2Edges, colors(2,:), 1, houseList)
plotNodes(pair2Nodes, colors(2,:), 25, houseList)



% tidy up axes (optional)
set(gca,'xdir','normal','ydir','normal');
hold off;


% saveas(gcf,strcat(savepath,strcat(savepath,num2str(currentPart), '_diameterGraphVisualization.fig'));
ax = gca;
exportgraphics(ax,strcat(savepath,num2str(currentPart), '_diameterGraphVisualization_600dpi.png'),'Resolution',600)



disp('done');



function plotEdges(edgeCell, edgeColor, edgeSize, houseList)
   
    % ----------  draw all edges  ----------
    for ee = 1:height(edgeCell)
        % find the indices of the two nodes in houseList
        [~, idx1] = ismember(edgeCell{ee,1}, houseList.target_collider_name);
        [~, idx2] = ismember(edgeCell{ee,2}, houseList.target_collider_name);

        % coordinates of the two end‑points
        x1 = houseList.transformed_collidercenter_x(idx1);
        y1 = houseList.transformed_collidercenter_y(idx1);
        x2 = houseList.transformed_collidercenter_x(idx2);
        y2 = houseList.transformed_collidercenter_y(idx2);

        % draw the line
        line([x1 x2], [y1 y2], 'Color', edgeColor, 'LineWidth', edgeSize);
    end

 
end


function plotNodes(nodeTable, nodeColor, nodeSize, houseList)
   

   % ----------  draw the nodes  ----------
    % keep only rows of houseList that belong to the nodes we want to show
    nodes = ismember(houseList.target_collider_name, nodeTable);
    x = houseList.transformed_collidercenter_x(nodes);
    y = houseList.transformed_collidercenter_y(nodes);

    scatter(x, y, nodeSize, nodeColor, 'filled');


end
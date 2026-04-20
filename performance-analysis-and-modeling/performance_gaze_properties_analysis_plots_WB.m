%% ------------------ performance_gaze_properties_analysis_plots_WB.m-----------------------

% --------------------script written by Jasmin L. Walter-------------------
% -----------------------jawalter@uni-osnabrueck.de------------------------

%   Purpose
%   -------
%   • Load the per‑participant gaze logs (``*_gazes_data_WB.mat``) for the
%     control‑group dataset.
%   • Compute a set of *non‑graph* gaze metrics for every participant, namely
%     - number of distinct houses viewed
%     - total number of gazes
%     - number & proportion of gazes that land on a house (i.e. not on
%       ``NH`` – "no‑hit" – or ``newSession`` markers)
%     - overall gaze duration
%     - dwell time on houses (absolute and relative to total gaze time)
%   • Merge these metrics with the previously calculated performance
%     overview (``overviewPerformance.csv``) and store the combined table.
%   • Produce, for each metric, a histogram and a scatter plot against the
%     mean navigation error (``meanPerformance``) together with a linear
%     regression line.  All figures are saved as 300 dpi PNG files.
%
%   Usage
%   -----
%   1. **Adjust the configuration block** at the beginning of the file:
%        • ``savepath`` – where the summary tables and all PNG figures will be
%          written.
%        • ``cd`` – change to the folder that contains ``overviewPerformance.csv``.
%        • ``gazePath`` – directory that holds the per‑participant gaze‐data
%          MAT files (named ``<ID>_gazes_data_WB.mat``).
%        • ``PartList`` – vector of participant IDs to be processed.
%   2. Ensure that ``overviewPerformance.csv`` is present in the working
%      directory (the file must contain a column named ``meanPerformance``).
%   3. Run the script in MATLAB (R2020b + recommended).  The console will list
%      each processed participant ID.
%   4. After the script finishes you will find:
%        – ``overviewGazeMeasures.mat`` and ``overviewGazeMeasures.csv`` in
%          ``savepath``.
%        – One histogram PNG and one performance‑scatter PNG for every numeric
%          column of the overview table (e.g. ``nrViewedHouses_histogram.png``,
%          ``nrViewedHouses_performance_scatter.png``).
%
%   Inputs
%   ------
%   • ``overviewPerformance.csv`` – table with at least the column
%     ``meanPerformance`` (mean navigation error per participant).
%   • ``<ParticipantID>_gazes_data_WB.mat`` – MATLAB file saved by the gaze‑
%     processing pipeline; contains a struct array ``gazes_data`` with the
%     fields ``hitObjectColliderName`` and ``clusterDuration`` (duration of a
%     fixation cluster in milliseconds).
%
%   Outputs (written to *savepath*)
%   -------
%   • ``overviewGazeMeasures.mat`` – MATLAB structure with the newly computed
%     gaze metrics for each participant.
%   • ``overviewGazeMeasures.csv`` – the same data in CSV format (convenient
%     for external statistics software).
%   • Several PNG files:
%        – ``<metric>_histogram.png``        – distribution of the metric across
%          participants.
%        – ``<metric>_performance_scatter.png`` – scatter of the metric vs.
%          ``meanPerformance`` with a fitted regression line.
%
%   License
%   -------
%   GNU General Public License v3.0 (GPL‑3.0) – see the LICENSE file in the
%   repository.
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


%% start script
clear all;

%% adjust the following variables: 

savepath = 'E:\WestbrookProject\Spa_Re\control_group\Analysis\non-graph-measures\';

cd 'E:\WestbrookProject\Spa_Re\control_group\Analysis\P2B_controls_analysis\performance_graph_properties_analysis\';


gazePath = 'E:\WestbrookProject\Spa_Re\control_group\Pre-processsing_pipeline\gazes_vs_noise\';


PartList = [1004 1005 1008 1010 1011 1013 1017 1018 1019 1021 1022 1023 1054 1055 1056 1057 1058 1068 1069 1072 1073 1074 1075 1077 1079 1080];




%% load overview of the mean performance of each participant
overviewPerformance = readtable('overviewPerformance.csv');





%% load gaze data and calculate gaze metrics


overviewGazeMeasures = overviewPerformance; 



for index = 1:length(PartList)
    currentPart = PartList(index);   
    disp(currentPart)
    
    file = strcat(gazePath, num2str(currentPart),'_gazes_data_WB.mat');
   
    %load data
    gazesData = load(file);
    gazesData = gazesData.gazes_data;
    % create table with necessary fields
    
    isNH = strcmp([gazesData.hitObjectColliderName],{'NH'});
    newSess = strcmp([gazesData.hitObjectColliderName],{'newSession'});
    
    
    overviewGazeMeasures.nrViewedHouses(index) = length(unique([gazesData(~isNH).hitObjectColliderName]));
    overviewGazeMeasures.nrGazes(index) = length(gazesData);
    overviewGazeMeasures.nrGazesOnHouses(index) = length(gazesData(~isNH));
    overviewGazeMeasures.nrGazesOnHousesPer(index) = length(gazesData(~isNH))/length(gazesData);

    overviewGazeMeasures.overallGazeDuration(index) = sum([gazesData.clusterDuration]);
    overviewGazeMeasures.dwellTimeOnHouses(index) = sum([gazesData(~isNH).clusterDuration]);
    overviewGazeMeasures.dwellTimeOnHousesPer(index) = sum([gazesData(~isNH).clusterDuration])/sum([gazesData.clusterDuration]);
        

end


%% save overviews
save([savepath 'overviewGazeMeasures'],'overviewGazeMeasures');
writetable(overviewGazeMeasures, [savepath, 'overviewGazeMeasures.csv']);


%% plots

for ii = 4:width(overviewGazeMeasures)

    figure()

    plotty = histogram(overviewGazeMeasures{:,ii});

    var = overviewGazeMeasures.Properties.VariableNames{ii};
    xlabel(var)
    ylabel('frequency')
    title(['histogram: number of', var]);
    
    exportgraphics(gcf, strcat(savepath, var, '_histogram.png'), 'Resolution',300);

    figure()
    x= overviewGazeMeasures{:,ii};
    y = overviewPerformance.meanPerformance;
    plotty2 = scatter(x,y,'filled');
    xlabel(var)
    ylabel('mean error')
    title([var ,' and performance'])
    
    % Calculate regression line
    p = polyfit(x, y, 1);  % Fit a first-order polynomial (i.e. a line)
    yfit = polyval(p, x);
    
    % Add regression line to plot
    hold on
    plot(x, yfit, 'r-')
    % legend('Data', 'Regression Line')
    hold off
    
    exportgraphics(gcf,strcat(savepath, var, '_performance_scatter.png'),'Resolution', 300);


end


disp('done')





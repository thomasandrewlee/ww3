% makeglobalww3spect.m
% this code will take .mat files output from readww3.m and aggregate them
% into global (and optionally, northern and southern hemisphere) average
% wave spectra over a given time interval and step.
%
% assumptions: ef variable being used, already collapsed on longitude with
% readww3.m, D from readww3 is in decibels
%
% thomas lee
% february 21, 2025

%% setup
close all
clear all
clc

%% settings
user_str = '/Users/thomaslee/';
c_output = [user_str,'Downloads/WW3_GLOB_SPECT/']; % output for .mat spectra 
c_input = [user_str,'Downloads/WW3_OUT_NEW_EF/']; %readww3.m output dir with mat
latstep = NaN; % in degrees, otherwise NaN for default value from input
twindow = 0; % 0 for all into one, NaN for default, otherwise a datenum
makeplots = true; % make psd pdf heatmap for each spectra
usepercentile = NaN; % NaN to use average, otherwise 0-100

% setup output
if ~isfolder(c_output)
    mkdir(c_output)
end

%% read and stitch data
% get dir contents
files = dir(c_input);
% get only .mat files
gidx = cellfun(@length,{files.name})>=4;
files = files(gidx);
gidx = cellfun(@(c) strcmpi(c(end-3:end),'.mat'),{files.name});
files = files(gidx);
% initialize structures
data = [];
lattitude = [];
frequency = [];
time = [];

% loop over files
for i = 1:length(files)
    % load file
    load([files(i).folder,'/',files(i).name])

    % trim / interpolate lat if need be
    if ~isnan(latstep)
        if latsetp==0 % collapse the lat field
            lat = 0;
            if ~isnan(usepercentile) % use percentile
                D = 10*log10(percentile(10.^(D/10),usepercentile,2));
            else % use average
                D = 10*log10(mean(10.^(D/10),2,"omitnan"));
            end
        else % window the lat field
            latbins = linspace(min(lat),max(lat),ceil(range(lat)/latstep)+1); % edges
            for j = 2:length(latbins) % loop
            end
            lat = latbins(1:end-1)+latstep/2
        end
    end

    % check if lat and frq match (and lon is length 1)
    if i==1
        % set lat and frq
    else
    end
    
    % stitch on tme dimension

end
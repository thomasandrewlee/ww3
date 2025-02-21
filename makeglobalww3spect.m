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
D0 = [];
lat0 = [];
f0 = [];
t0 = [];

% loop over files
for i = 1:length(files)
    % load file
    load([files(i).folder,'/',files(i).name])
    disp(['Read file: ',files(i).folder,'/',files(i).name]);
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
            newD = nan(size(D,1),length(latbins)-1,size(D,3:4));
            for j = 2:length(latbins) % loop
                % get lats of interest
                lidx = find((latbins(j-1) <= lat) & (lat <= latbins(j)));
                tmpdat = 10.^(D(:,lidx,:,:)/10);
                % compute average / percentile
                if ~isnan(usepercentile)
                    D = 10*log10(percentile(tmpdat,usepercentile,2));
                else
                    newD(:,j-1,:,:) = 10*log10(mean(tmpdat,2,"omitnan"));
                end
            end
            lat = latbins(1:end-1)+latstep/2;
            D = newD;
        end
    end

    % check if lat and frq match (and lon is length 1)
    if i==1
        % set lat and frq
        lat0 = lat; f0 = f;
    else
        % check lon is 1
        if size(D,1)~=1
            error('Hey! For some reason, the longitude axis has length greater than one!');
        end
        % check values
        if ~isequal(lat,lat0) | ~isequal(f0,f)
            error('Either the latitude or frequency does not match!');
        end
    end
    
    % stitch on tme dimension
    t0 = [t0 t];
    D0 = cat(4,D0,D);
end
% clear and swap
D = D0;
lat = lat0;
t = t0;
f = f0;
clear D0 lat0 t0 f0

%% divide into time bins
% window time
tbins = linspace(min(t),max(t),ceil(range(t)/twindow)+1); % edges
% initialize the new spectra
newD = nan(size(D,1),length(latbins)-1,size(D,3:4));
for j = 2:length(latbins) % loop
    % get times of interest
    lidx = find((latbins(j-1) <= lat) & (lat <= latbins(j)));
    tmpdat = 10.^(D(:,lidx,:,:)/10);
    % compute average / percentile
    if ~isnan(usepercentile)
        D = 10*log10(percentile(tmpdat,usepercentile,2));
    else
        newD(:,j-1,:,:) = 10*log10(mean(tmpdat,2,"omitnan"));
    end
    % make plot for that spectra
    if makeplots

    end
end
t = tbins(1:end-1)+twindow/2;
D = newD;
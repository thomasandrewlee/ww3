% ww3climatology.m
% This script takes .mat files of data from WW3 processed using readww3.m
% and makes plots along seasonal bins in a spatial sense for the ww3 data.
% Also does the standard deviation.
%
% Created on: Jun 23, 2025
% Created by: Thomas Lee
%

%% initialize
close all
clear all
clc

%% settings
% usr_str = '/Users/tl7869/';
usr_str = '/Users/thomaslee/';
% data source
%c_datain = [usr_str,'Desktop/WW3_OUT_MED_P2L/'];
c_datain = [usr_str,'Downloads/WW3_OUT_MED_P2L/'];
%data output
c_dataout = [usr_str,'Desktop/WW3Seasons/'];
% map bounds (adjust these to stay in memory)
usedefaultbounds = false;
latmin = 35;
latmax = 44;
latstp = 0.5;
lonmin = -2; 
lonmax = 11; 
lonstp = 0.5;
% time steps and bounds for doy
twindowlen = 5; % length (in days)
twindowovp = 2; % overlap (in days)
twindowstp = 1; % step length (in days)
% plotting options
fixcbounds = true;
c_coastmap = []; % coastline data location

%% check output
if ~isfolder(c_dataout)
    mkdir(c_dataout);
end

%% data read
% initialize lat and lon vectors
if ~usedefaultbounds
    LAT = latmin:latstp:latmax; 
    LON = lonmin:lonstp:lonmax;
    % meshgrid version
    [MLON,MLAT] = meshgrid(LAT,LON);
end

% intialize data vector
DAT = [];

% intialize time vector
TME = [];

% get directory contents
files = dir(c_datain);

% filter down to those longer than 4 characters
midx = find(cellfun(@length,{files.name})>=4);
files = files(midx);

% filter down to mat files
midx = find(cellfun(@(c) strcmpi(c(end-3:end),'.mat'),{files.name}));
files = files(midx);

% loop over files
for i = 1:length(files)
    % read file
    disp([files(i).folder,'/',files(i).name]);
    whos("-file",[files(i).folder,'/',files(i).name])
    load([files(i).folder,'/',files(i).name]); % should load lat lon D t f
    % interpolate if not using bounds
    if usedefaultbounds 
        % if the first time, make lat and lon from variables
        if i==1
            LAT = lat;
            LON = lon;
            FRQ = f;
        end

        % add time
        TME = [TME; t]; % t is datenum

        % add data
        DAT = cat(4,DAT,D);

    else % do interpolation on lat and lons
        % if the first time, get f
        if i==1
            FRQ = f;
        end

        % setup temporary D
        Dint = nan(length(LON),length(LAT),length(f),length(t));

        % interpolate onto DAT size
        for j = 1:length(t)
            for k = 1:length(f)
                Dint(:,:,k,j) = interp2(lon, lat, squeeze(D(:,:,k,j))', MLON, MLAT);
            end
        end

        % add DAT
        DAT = cat(4,DAT,Dint);

        % add time
        TME = [TME; t]; % t is datenum

    end
end

%% reprocess time by doy
% get new time
tdoy = rem()

%% bin by year segments within spatial bins
% find window centers
wndctr = 
% find window starts
wndstr = 

%% plot power as maps
subplot(N,M,1) % make grid of plots?

%% plot std
% makeglobalww3spect.m
% this code will take .mat files output from readww3.m and aggregate them
% into global (and optionally, northern and southern hemisphere) average
% wave spectra over a given time interval and step.
%
% assumptions: ef variable being used, already collapsed on longitude with
% readww3.m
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

%% read data
% get dir contents

% get only .mat files

% initialize structures
D
lat
f
t

% loop over files
for i = 1:length(files)
    % stitch
end
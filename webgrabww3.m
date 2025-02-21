% webgrabww3.m
% this code will grab data from:
%   https://data-ww3.ifremer.fr/PROJECT/CCI/RUNS/GLOB-30M/
% the code can grab either ef or p2l data
% the format expected for urls is:
%   https://data-ww3.ifremer.fr/PROJECT/CCI/RUNS/GLOB-30M/2023/FIELD_NC/CCI_WW3-GLOB-30M_202310_ef.nc
% data looks like it spans 1991 to 2024
%
% thomas lee
% february 19 2025
%

%% setup
close all
clear all
clc

%% settings
httpurl1 = 'https://data-ww3.ifremer.fr/PROJECT/CCI/RUNS/GLOB-30M/'; % first part of path
year_range = 1991:2024;
%year_range = 2021:2023;
httpurl2 = '/FIELD_NC/'; % second part of path
ftmp1 = 'CCI_WW3-GLOB-30M'; % first part of filename
varname = 'ef'; % ef or p2l
%c_out_nc = '/Users/tl7869/Downloads/WW3_2021_23/test_ef/'; % where to save nc files
c_out_nc = '/Volumes/WW3/EF/'; %directory to save nc files

%% construct file names to loop over
fnames.path = [];
fnames.file = [];
fcount = 0;
for i = 1:length(year_range)
    for j = 1:12 % months
        fcount = fcount+1;
        fnames(fcount).path = [httpurl1,num2str(year_range(i)),httpurl2];
        ftmp2 = ['_',num2str(year_range(i)),num2str(j,'%02i'),'_',varname,'.nc'];
        fnames(fcount).file = [ftmp1,ftmp2];
    end
end

%% loop over files and save
for i = 1:length(fnames)
    downloadOptions = weboptions('Timeout', Inf);
    % Download the file
    websave([c_out_nc,fnames(i).file], [fnames(i).path,fnames(i).file], downloadOptions);
    % report
    disp(['Saved ',fnames(i).path,fnames(i).file,' as ',c_out_nc,fnames(i).file]);
end


% simple example to directly read ncf
% urlFilePath = "https://remotetest.unidata.ucar.edu/thredds/fileServer/testdata/";
% urlFileName = "2004050300_eta_211.nc";
% url = urlFilePath + urlFileName + "#mode=bytes";
% 
% info = ncinfo(url)
% 
% varName = info.Variables(3).Name
% 
% dateChars = ncread(url,varName)



% complicated NASA example -- hopefully it's easier than this!
% % Define the URL for the Earthdata Login token service and your credentials
% tokenService = 'https://urs.earthdata.nasa.gov/api/users/find_or_create_token';
% username = 'yourUsername';
% password =  'yourpassword';
% credentials = matlab.net.base64encode([username ':' password]);
% % Define headers for the token request
% headers = struct('name', 'Authorization', 'value', ['Basic ' credentials]);
% % Obtain the token
% options = weboptions('HeaderFields', {headers.name, headers.value});
% tokenResponse = webwrite(tokenService, options);
% token = tokenResponse.access_token;
% % Now use the token to set the HTTP request header for file download
% fileHeaders = struct('name', 'Authorization', 'value', ['Bearer ' token]);
% downloadOptions = weboptions('HeaderFields', {fileHeaders.name, fileHeaders.value}, 'Timeout', Inf);
% % Define the URL of the file to download and the local filename
% fileurl = 'https://cddis.nasa.gov/archive/gnss/data/daily/2021/143/21h/MAR700SWE_R_20211430000_01D_SN.rnx.gz';
% filename = 'RINEXFile.rnx.gz';
% % Download the file
% websave(filename, fileurl, downloadOptions);
% ans = '/users/mss.system.qkQ0UA/RINEXFile.rnx.gz'

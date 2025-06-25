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
usedefaultbounds = true;
latmin = 35;
latmax = 44;
latstp = 0.5;
lonmin = -2; 
lonmax = 11; 
lonstp = 0.5;
% time steps and bounds for doy
twindowlen = 61; % length (in days) (must be odd!)
twindowstp = 1; % step length (in days)
% plotting options
fixcbounds = true;
c_coastmap = [usr_str,'Research/10m_coastline/coast.mat']; % coastline data location
makeanim = true; % animate seasonal progression with time for plotfrq
plotfrq = [0.1,0.2,0.3]; % frequencies to make plots at
plotdoy = [79,171,265,355]; % doy to make plots at
% march 20 (79, spring equinox)
% june 20 (171, summer solstice)
% september 22 (265, fall equinox)
% december 21 (355, winter solstice)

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

    else % do interpolation on lat and lons (this is very slow!)
        % if the first time, get f
        if i==1
            FRQ = f;
        end

        % setup temporary D
        Dint = nan(length(LON),length(LAT),length(f),length(t));

        % interpolate onto DAT size
        for j = 1:length(t)
            for k = 1:length(f)
                [mlon,mlat] = meshgrid(lon,lat);
                latall = reshape(mlat,[length(lat)*length(lon),1]);
                lonall = reshape(mlon,[length(lat)*length(lon),1]);
                Dall = reshape(squeeze(D(:,:,k,j)),[length(lat)*length(lon),1]);
                intobj = scatteredInterpolant(double(lonall),double(latall),double(Dall));
                Dint(:,:,k,j) = intobj(MLON,MLAT);
            end
        end

        % add DAT
        DAT = cat(4,DAT,Dint);

        % add time
        TME = [TME; t]; % t is datenum

    end
end

%% reprocess time by doy
% convert to datetime
TME = datetime(TME,'ConvertFrom','datenum');

% get new time (this removes less than daily resolution)
DOY = day(TME,'dayofyear');

%% bin by year segments within spatial bins
% find window centers
wndctr = 1:twindowstp:365;
if rem(twindowlen,2)==1
    % find window starts
    wndstr = wndctr-floor(twindowlen/2);
    % find window ends
    wndend = wndstr+twindowlen;
else
    error("''twindowlen'' should be an odd number!")
end

% initialize DOYDAT for binned data
DOYDAT = nan(length(LON),length(LAT),length(FRQ),length(wndctr));
DOYSTD = nan(length(LON),length(LAT),length(FRQ),length(wndctr));

% loop over and fill DOYDAT
for i = 1:length(wndctr)
    % get subset
    if wndstr(i)<=0 % overflow low
        didx = find((DOY>=wndstr(i)+365)|(DOY<=wndend(i)));
    elseif wndend(i)>=365 % overflow high
        didx = find((DOY>=wndstr(i))|(DOY<=wndend(i)-365));
    else % normal case
        didx = find((DOY>=wndstr(i))&(DOY<=wndend(i)));
    end

    % average over time
    doydattmp = DAT(:,:,:,didx);

    % write to DOYDAT
    DOYDAT(:,:,:,i) = median(doydattmp,4,"omitnan");
    DOYSTD(:,:,:,i) = std(doydattmp,0,4,"omitnan");
end

%% read coastline data
whos("-file",c_coastmap)
load(c_coastmap);
clat = lat;
clon = lon;

%% plot power as maps
% plot histogram
hf0 = figure;
for i = 1:length(plotfrq)
    [~,fidx] = min(abs(plotfrq(i)-FRQ));
    subplot(1,length(plotfrq),i);
    histogram(reshape(DOYDAT(:,:,fidx,:),[numel(DOYDAT(:,:,fidx,:)),1]));
    title(['Power Distribution @',num2str(FRQ(fidx)),'Hz']);
    bookfonts_TNR(12);
end
savefig([c_dataout,'hist'],hf0.Number,'pdf');

% grid plots
hf1 = figure; % new figure
count = 0; % initialize count
for i = 1:length(plotfrq)
    % get target frequency index
    [~,fidx] = min(abs(plotfrq(i)-FRQ));
    % determine cbounds
    if fixcbounds
        cmin = prctile(DOYDAT(:,:,fidx,:),20,"all");
        cmax = prctile(DOYDAT(:,:,fidx,:),95,"all");
    end
    % loop over plot days to make grid plot
    for j = 1:length(plotdoy)
        % get target day index
        [~,didx] = min(abs(plotdoy(j)-wndctr));
        % advance count
        count = count+1;
        % create subplot
        ha = subplot(length(plotfrq),length(plotdoy),count); % make grid of plots
        % plot power
        imagesc(ha,LON,LAT,DOYDAT(:,:,fidx,didx)');
        ha.YDir = 'normal';
        hold(ha,'on');
        plot(ha,clon,clat,'w','LineWidth',1) % coastline
        xlim([lonmin,lonmax]);
        ylim([latmin,latmax]);
        colorbar();
        %axis equal;
        bookfonts_TNR(10);
        title(['DOY: ',num2str(wndctr(didx)),' @',num2str(FRQ(fidx)),'Hz']);
        if fixcbounds
            clim([cmin,cmax]);
        end
    end
    % make animations at this frequency if desired
    if makeanim
        % make animation dir
        if ~isfolder([c_dataout,num2str(FRQ(fidx)),'Hz_pow/'])
            mkdir([c_dataout,num2str(FRQ(fidx)),'Hz_pow/'])
        end
        % loop and plot
        for j = 1:length(wndctr)
            hf2 = figure; ha = axes;
            imagesc(ha,LON,LAT,DOYDAT(:,:,fidx,j)');
            ha.YDir = 'normal';
            hold(ha,'on');
            plot(ha,clon,clat,'w','LineWidth',1) % coastline
            xlim([lonmin,lonmax]);
            ylim([latmin,latmax]);
            colorbar();
            title(['DOY: ',num2str(wndctr(j)),' @',num2str(FRQ(fidx)),'Hz']);
            if fixcbounds
                clim([cmin,cmax]);
            end
            bookfonts_TNR(12);
            savefig([c_dataout,num2str(FRQ(fidx)),'Hz_pow/',num2str(wndctr(j))],hf2.Number,'png');
            close(hf2);
        end
    end
end
savefig([c_dataout,'seasonalpowermap'],hf1.Number,'pdf');


%% plot std as maps

%% plot power and std averaged over space as spectrograms

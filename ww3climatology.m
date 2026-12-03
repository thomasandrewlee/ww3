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
%usr_str = '/Users/tl7869/';
usr_str = '/Users/thomaslee/';
% data source
%c_datain = [usr_str,'Desktop/WW3_OUT_NATL_2021_2025_P2L_1500/'];
c_datain = [usr_str,'Desktop/WW3_OUT_MED_202101_202603_P2L_1500_sq/'];
%data output
%c_dataout = [usr_str,'Desktop/WW3Seasons_NATL_1500/'];
c_dataout = [usr_str,'Desktop/WW3Seasons_MED_1500_sq/'];
% map bounds (adjust these to stay in memory)
usedefaultbounds = false;
latmin = 35; % med
latmax = 44;
latstp = 0.5;
lonmin = -2; 
lonmax = 11; 
lonstp = 0.5;
% latmin = 10; % North Atl
% latmax = 76;
% latstp = 2;
% lonmin = -84; 
% lonmax = 30; 
% lonstp = 2;
tstep = 1; % in indices
% time steps and bounds for doy
twindowlen = 61; % length (in days) (must be odd!)
twindowstp = 1; % step length (in days)
% for aggregating data
usemedian = true; % if false, use mean
% plotting options
fixcbounds = true;
c_coastmap = [usr_str,'Research/10m_coastline/coast.mat']; % coastline data location
makeanim = true; % animate seasonal progression with time for plotfrq
animstep = 5; % multiple of twindowstp
plotfrq = [0.1,0.2,0.3,0.5]; % frequencies to make plots at
plotdoy = [79,171,265,355]; % doy to make plots at
    % march 20 (79, spring equinox)
    % june 20 (171, summer solstice)
    % september 22 (265, fall equinox)
    % december 21 (355, winter solstice)
% threshold behavior for event counting
threshper = 95; % percentile

%% check output
if ~isfolder(c_dataout)
    mkdir(c_dataout);
end

if isfile([c_dataout,'savefile.mat'])
    load([c_dataout,'savefile.mat']);
else
    %% data read
    % initialize lat and lon vectors
    if ~usedefaultbounds
        LAT = latmin:latstp:latmax; 
        LON = lonmin:lonstp:lonmax;
        % meshgrid version
        % [MLON,MLAT] = meshgrid(LAT,LON);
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
            [tmprow,tmpcol] = size(t);
            if tmprow == 1
                TME = [TME; t']; % t is datenum
            elseif tmpcol == 1
                TME = [TME; t];
            else
                error('Dimensions of ''t'' not expected, something wrong!')
            end
    
            % add data
            DAT = cat(4,DAT,D);
    
        else % do interpolation on lat and lons (this is very slow!)
            % if the first time, get f
            if i==1
                FRQ = f;
            end
    
            % interpolate times if need be
            tidx = 1:tstep:length(t);
    
            % setup temporary D
            Dint = nan(length(LON),length(LAT),length(f),length(tidx));
    
            % OLD AND SLOW WAY
            % interpolate onto DAT size
            % [mlon,mlat] = meshgrid(lon,lat);
            % latall = reshape(mlat,[length(lat)*length(lon),1]);
            % lonall = reshape(mlon,[length(lat)*length(lon),1]);
            % tic;
            % for j = tidx
            %     disp([datestr(t(j)),'      ',num2str(toc),'s elaspsed']);
            %     for k = 1:length(f)
            %         Dall = reshape(squeeze(D(:,:,k,j)),[length(lat)*length(lon),1]);
            %         intobj = scatteredInterpolant(double(lonall),double(latall),double(Dall));
            %         Dint(:,:,k,j) = intobj(MLON,MLAT);
            %     end
            % end
    
            % pre-compute indices
            [mlat,mlon] = meshgrid(lat,lon);
            latall = reshape(mlat,[length(lat)*length(lon),1]);
            lonall = reshape(mlon,[length(lat)*length(lon),1]);
            tic;
            pidx = cell(length(LON),length(LAT));
            for m = 1:length(LON)
                for n = 1:length(LAT)
                    lonidx = find((lonall<=LON(m)+lonstp/2)&((lonall>=LON(m)-lonstp/2)));
                    latidx = find((latall<=LAT(n)+latstp/2)&((latall>=LAT(n)-latstp/2)));
                    pidx{m,n} = intersect(lonidx,latidx);  % indexing future Dall
                end
            end
            % Loop over
            for j = tidx
                disp([datestr(t(j)),'      ',num2str(toc),'s elaspsed']);
                for k = 1:length(f)
                    Dall = 10.^(reshape(squeeze(D(:,:,k,j)),[length(lat)*length(lon),1])/10);
                    for m = 1:length(LON)
                        for n = 1:length(LAT)
                            if usemedian
                                Dint(m,n,k,j) = 10*log10(median(Dall(pidx{m,n}),"omitnan"));
                            else
                                Dint(m,n,k,j) = 10*log10(mean(Dall(pidx{m,n}),"omitnan"));
                            end
                        end
                    end
                end
            end
    
            % add DAT
            DAT = cat(4,DAT,Dint);
    
            % add time
            [tmprow,tmpcol] = size(t);
            if tmprow == 1
                TME = [TME; t']; % t is datenum
            elseif tmpcol == 1
                TME = [TME; t];
            else
                error('Dimensions of ''t'' not expected, something wrong!')
            end
    
        end
    end
    save([c_dataout,'savefile.mat'],'DAT','TME','LAT','LON','FRQ','-v7.3')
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
    if usemedian
        DOYDAT(:,:,:,i) = 10*log10(median(10.^(doydattmp/10),4,"omitnan"));
    else
        DOYDAT(:,:,:,i) = 10*log10(mean(10.^(doydattmp/10),4,"omitnan"));
    end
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
hf0.Position = [1 1 1000 500];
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
hf1.Position = [1 1 1000 500];
if makeanim
    hf2 = figure; % initialize figure
    hf2.Position = [1 1 1000 500];
end
count = 0; % initialize count
for i = 1:length(plotfrq)
    % get target frequency index
    [~,fidx] = min(abs(plotfrq(i)-FRQ));
    % determine cbounds
    if fixcbounds
        cmin = prctile(DOYDAT(:,:,fidx,:),20,"all");
        cmax = prctile(DOYDAT(:,:,fidx,:),95,"all");
    end
    % set figure
    set(0,'CurrentFigure',hf1);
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
        bookfonts_TNR(8);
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
        for j = 1:animstep:length(wndctr)
            %hf2 = figure; 
            set(0,'CurrentFigure',hf2);
            ha = axes;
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
            clf(hf2,'reset');
        end
    end
end
savefig([c_dataout,'seasonalpowermap'],hf1.Number,'pdf');
close(hf2);

%% plot std as maps
% grid plots using same structure as power
hf3 = figure; % new figure
hf3.Position = [1 1 1000 500];
if makeanim
    hf4 = figure; % initialize for animations
    hf4.Position = [1 1 1000 500];
end
count = 0; % initialize count
for i = 1:length(plotfrq)
    % get target frequency index
    [~,fidx] = min(abs(plotfrq(i)-FRQ));
    % determine cbounds
    if fixcbounds
        cmin = prctile(DOYSTD(:,:,fidx,:),20,"all");
        cmax = prctile(DOYSTD(:,:,fidx,:),95,"all");
    end
    % set figure
    set(0,'CurrentFigure',hf3);
    % loop over plot days to make grid plot
    for j = 1:length(plotdoy)
        % get target day index
        [~,didx] = min(abs(plotdoy(j)-wndctr));
        % advance count
        count = count+1;
        % create subplot
        ha = subplot(length(plotfrq),length(plotdoy),count); % make grid of plots
        % plot power
        imagesc(ha,LON,LAT,DOYSTD(:,:,fidx,didx)');
        ha.YDir = 'normal';
        hold(ha,'on');
        plot(ha,clon,clat,'w','LineWidth',1) % coastline
        xlim([lonmin,lonmax]);
        ylim([latmin,latmax]);
        colorbar();
        %axis equal;
        bookfonts_TNR(8);
        title(['DOY: ',num2str(wndctr(didx)),' @',num2str(FRQ(fidx)),'Hz']);
        if fixcbounds
            clim([cmin,cmax]);
        end
    end
    % make animations at this frequency if desired
    if makeanim
        % make animation dir
        if ~isfolder([c_dataout,num2str(FRQ(fidx)),'Hz_std/'])
            mkdir([c_dataout,num2str(FRQ(fidx)),'Hz_std/'])
        end
        % loop and plot
        for j = 1:animstep:length(wndctr)
            %hf2 = figure; 
            set(0,'CurrentFigure',hf4);
            ha = axes;
            imagesc(ha,LON,LAT,DOYSTD(:,:,fidx,j)');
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
            savefig([c_dataout,num2str(FRQ(fidx)),'Hz_std/',num2str(wndctr(j))],hf4.Number,'png');
            clf(hf4,'reset');
        end
    end
end
savefig([c_dataout,'seasonalstdmap'],hf3.Number,'pdf');
close(hf4);

%% plot power and std averaged over space as spectrograms
% initialize spectrogram arrays
SPECTDOYDAT = nan(length(FRQ),length(wndctr));
SPECTDOYSTD = nan(length(FRQ),length(wndctr));

% average over space for each frequency and time
for i = 1:length(FRQ)
    for j = 1:length(wndctr)
        if usemedian
            SPECTDOYDAT(i,j) = 10*log10(median(10.^(DOYDAT(:,:,i,j)/10),"all","omitnan"));
        else
            SPECTDOYDAT(i,j) = 10*log10(mean(10.^(DOYDAT(:,:,i,j)/10),"all","omitnan"));
        end
        SPECTDOYSTD(i,j) = median(DOYSTD(:,:,i,j),"all","omitnan");
    end
end

% initialize figures and plot
hf5 = figure;
hf5.Position = [1 1 1000 500];
ha = subplot(2,1,1);
imagesc(ha,wndctr,FRQ,SPECTDOYDAT);
ha.YDir = 'normal';
colorbar();
title('Power Climatology');
bookfonts_TNR(10);
ha = subplot(2,1,2);
imagesc(ha,wndctr,FRQ,SPECTDOYSTD);
ha.YDir = 'normal';
colorbar();
title('Standard Deviation of Power Climatology');
bookfonts_TNR(10);
savefig([c_dataout,'spectrograms'],hf5.Number,'pdf');

%% make time series spectrograms of data
% create spectrograms averaged over space 
SPECTDAT = nan(length(FRQ),length(TME));
SPECTSTD = nan(length(FRQ),length(TME));
% we may need to decimate or time-average at some scale beyond hourly

% average over space for each frequency and time
for i = 1:length(FRQ)
    for j = 1:length(TME)
        if usemedian
            SPECTDAT(i,j) = 10*log10(median(10.^(DAT(:,:,i,j)/10),"all","omitnan"));
        else
            SPECTDAT(i,j) = 10*log10(mean(10.^(DAT(:,:,i,j)/10),"all","omitnan"));
        end
        SPECTSTD(i,j) = std(DAT(:,:,i,j),0,"all","omitnan");
    end
end

% intiailize figure
hf6 = figure;
% power (spatially averaged)
hf6.Position = [1 1 1000 500];
ha = subplot(2,1,1);
imagesc(ha,TME,1 ./FRQ,SPECTDAT);
ha.YDir = 'reverse';
ha.YLabel.String = 'Period (s)';
cb = colorbar();
cb.Label.String = 'dB';
title('Power');
bookfonts_TNR(14);
ha = subplot(2,1,2);
% standard deviation (spatial)
imagesc(ha,TME,1 ./FRQ,SPECTSTD);
ha.YDir = 'reverse';
ha.YLabel.String = 'Period (s)';
cb = colorbar();
cb.Label.String = 'dB';
title('Standard Deviation of Power');
bookfonts_TNR(14);
savefig([c_dataout,'spectrograms_timeseries'],hf6.Number,'pdf');

%% make time series and seasonal plots of data at frequencies
%initialize figures
hf7 = figure;
hf7.Position = [1 1 1000 500];
hf8 = figure;
hf8.Position = [1 1 1000 500];
hf9 = figure;
hf9.Position = [1 1 1000 500];

% initialize data vectors
FDAT = nan(length(plotfrq),length(TME)); % time series version by frq
FDAT2 = nan(length(plotfrq),length(TME)); % time series version without seasons by frq
FDATDOY = nan(length(plotfrq), length(wndctr)); % seasonal version by frq

% loop over plot frequencies
for i = 1:length(plotfrq)

    % find fidx relative to FRQ
    [~,fidx] = min(abs(plotfrq(i)-FRQ));

    % get data for seasons and time
    FDAT(i,:) = SPECTDAT(fidx,:);
    FDATDOY(i,:) = SPECTDOYDAT(fidx,:);

    % get season removed data
    seastmp = nan(1,length(TME));
    for j = 1:length(TME)
        [~,didx] = min(abs(wndctr-DOY(j)));
        seastmp(j) = FDATDOY(i,didx);
    end
    FDAT2(i,:) = FDAT(i,:)-seastmp;

    % plot the seasonal bit
    set(0,'CurrentFigure',hf7);
    ha = subplot(length(plotfrq),1,i);
    plot(ha,wndctr,FDATDOY(i,:),'k');
    title(ha,['Seasonality @',num2str(FRQ(fidx)),'Hz']);
    xlabel('DOY');
    bookfonts_TNR(12);
    
    % plot the timeseries bit
    set(0,'CurrentFigure',hf8);
    ha = subplot(length(plotfrq),1,i);
    plot(ha,TME,FDAT(i,:),'k');
    title(ha,['Power @',num2str(FRQ(fidx)),'Hz']);
    bookfonts_TNR(12);

    % plot the seasonally corrected timeseries bit
    set(0,'CurrentFigure',hf9);
    ha = subplot(length(plotfrq),1,i);
    plot(ha,TME,FDAT2(i,:),'k');
    title(ha,['Seasonality Removed Power @',num2str(FRQ(fidx)),'Hz']);
    bookfonts_TNR(12);

    % identify threshold exceedance of total power based on seasonal behaviour
    threshamp = prctile(FDAT2(i,:),threshper);
    gidx = find(FDAT2(i,:) >= threshamp);
    hold(ha,'on');
    hp = plot(ha,ha.XLim,[threshamp threshamp],'r-');
    scatter(ha,TME(gidx),FDAT2(i,gidx),'ro');
    legend(ha,hp,[num2str(threshper),'th percentile'],'Location','southeast');
    bookfonts_TNR(12);

end
% save figures
savefig([c_dataout,'lines_seasonal'],hf7.Number,'pdf');
savefig([c_dataout,'lines_time'],hf8.Number,'pdf')
savefig([c_dataout,'lines_time_noseason'],hf9.Number,'pdf')


%% write out the data
save([c_dataout,'data.mat'], ...
    'LON','LAT',...
    'FRQ','plotfrq',...
    'TME','DOY','plotdoy','wndctr',...
    'SPECTDAT','SPECTDOYDAT', ...
    'DOYDAT','FDAT','FDAT2','FDATDOY','-v7.3');
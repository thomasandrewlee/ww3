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
%
% last updated: july 17, 2025
% added lon collapse automatically if not done previously
% 
% last updated: juy 21, 2025
% this isn't working for some reason by doing one after the other,
% replacing the routine used here with one modded from ww3climatology.m


%% setup
close all
clear all
clc

%% settings
user_str = '/Users/tl7869/';
c_output = [user_str,'Downloads/WW3_NATL_SPECT/P2L/']; % output for .mat spectra 
c_input = [user_str,'Desktop/WW3_OUT_NATL_P2L_1500/']; %readww3.m output dir with mat
%latstep = 0; % in degrees, otherwise NaN for default value from input (DEPRECATED)
latmin = 10; % North Atl
latmax = 76;
latstp = 200; % set this to double the range if one bin is desired
tstep = 1; % in indices
twindow = 0; % 0 for all into one, NaN for default, otherwise a datenum
%twindow = datenum(1,0,0); % 0 for all into one, NaN for default, otherwise a datenum
makeplots = true; % make psd pdf heatmap for each spectra
usepercentile = NaN; % NaN to use average, otherwise 0-100
flatearth = false; % use a flat earth assumption (don't correct for curvature)

% setup output
if ~isfolder(c_output)
    mkdir(c_output);
end
if makeplots
    if ~isfolder([c_output,'plots'])
        mkdir([c_output,'plots']);
    end
end

% %% read and stitch data
% % get dir contents
% files = dir(c_input);
% % get only .mat files
% gidx = cellfun(@length,{files.name})>=4;
% files = files(gidx);
% gidx = cellfun(@(c) strcmpi(c(end-3:end),'.mat'),{files.name});
% files = files(gidx);
% % initialize structures
% D0 = [];
% lat0 = [];
% f0 = [];
% t0 = [];
% 
% % loop over files
% for i = 1:length(files)
%     % load file
%     load([files(i).folder,'/',files(i).name])
%     disp(['Read file: ',files(i).folder,'/',files(i).name]);
%     % trim / interpolate lat if need be
%     if ~flatearth
%         surftmp = ((pi/180)^2)*cos(pi/180*(lat));
%         D = 10*log10((10.^(D/10)).*surftmp');
%     end
%     NaNwghts = [];
%     if size(D,1)>1
%         warning("Collapsing the longitude field!")
%         lon = 0;
%         % record NaN counts per latitude for weighting (Assuming no NaN
%         % variation with time and freq)
%         NaNwghts = sum(~isnan(D(:,:,1,1)),1);
%         % get data
%         if ~isnan(usepercentile) % use percentile
%             D = 10*log10(prctile(10.^(D/10),usepercentile,1));
%         else % use average
%             D = 10*log10(mean(10.^(D/10),1,"omitnan"));
%         end
%     end
%     if ~isnan(latstep)
%         if latstep==0 % collapse the lat field
%             lat = 0;
%             if ~isnan(usepercentile) % use percentile
%                 D = 10*log10(prctile(10.^(D/10),usepercentile,2));
%                 if ~isempty(NaNwghts)
%                     warning('Weighting from longitude collapse not considered!')
%                 end
%             else % use average
%                 if ~isempty(NaNwghts)
%                     D = 10*log10(mean(10.^(D/10),2,"omitnan",Weights=NaNwghts));
%                 else
%                     D = 10*log10(mean(10.^(D/10),2,"omitnan"));
%                 end
%             end
%         else % window the lat field
%             latbins = linspace(min(lat),max(lat),ceil(range(lat)/latstep)+1); % edges
%             newD = nan([size(D,1), length(latbins)-1, size(D,3:4)]);
%             for j = 2:length(latbins) % loop
%                 % get lats of interest
%                 lidx = find((latbins(j-1) <= lat) & (lat <= latbins(j)));
%                 tmpdat = 10.^(D(:,lidx,:,:)/10);
%                 % compute average / percentile
%                 if ~isnan(usepercentile)
%                     newD(:,j-1,:,:) = 10*log10(prctile(tmpdat,usepercentile,2));
%                 else
%                     newD(:,j-1,:,:) = 10*log10(mean(tmpdat,2,"omitnan"));
%                 end
%             end
%             lat = latbins(1:end-1)+latstep/2;
%             D = newD;
%             if ~isempty(NaNwghts)
%                 warning('Weightin1g from longitude collapse not considered!')
%             end
%         end
%     end
% 
%     % check if lat and frq match (and lon is length 1)
%     if i==1
%         % set lat and frq
%         lat0 = lat; f0 = f;
%     else
%         % check lon is 1
%         if size(D,1)~=1
%             error('Hey! For some reason, the longitude axis has length greater than one!');
%         end
%         % check values
%         if ~isequal(lat,lat0) | ~isequal(f0,f)
%             error('Either the latitude or frequency does not match!');
%         end
%     end
% 
%     % stitch on tme dimension
%     [tmprow,tmpcol] = size(t);
%     if tmprow == 1
%         t0 = [t0; t']; % t is datenum
%     elseif tmpcol == 1
%         t0 = [t0; t];
%     else
%         error('Dimensions of ''t'' not expected, something wrong!')
%     end
%     %t0 = [t0 t];
%     D0 = cat(4,D0,D);
% end
% % clear and swap
% D = D0;
% lat = lat0;
% t = t0;
% f = f0;
% clear D0 lat0 t0 f0
%% data read
% initialize lat and lon vectors
LAT = latmin:latstp:latmax; 
LON = ones(size(LAT)); % this is basically now just a placeholder
% meshgrid version
[MLON,MLAT] = meshgrid(LAT,LON);

% intialize data vector
DAT = [];

% intialize time vector
TME = [];

% get directory contents
files = dir(c_input);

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
    % do interpolation on lat and lons (this is very slow!)
    % if the first time, get f
    if i==1
        FRQ = f;
    end

    % interpolate times if need be
    tidx = 1:tstep:length(t);

    % setup temporary D
    Dint = nan(1,length(LAT),length(f),length(tidx));

    % pre-compute indices
    [mlat,mlon] = meshgrid(lat,lon);
    latall = reshape(mlat,[length(lat)*length(lon),1]);
    lonall = reshape(mlon,[length(lat)*length(lon),1]);
    tic;
    pidx = cell(1,length(LAT));
    for n = 1:length(LAT)
        pidx{1,n} = find((latall<=LAT(n)+latstp/2)&((latall>=LAT(n)-latstp/2)));
    end
    % Loop over
    for j = tidx
        disp([datestr(t(j)),'      ',num2str(toc),'s elaspsed']);
        for k = 1:length(f)
            Dall = 10.^(reshape(squeeze(D(:,:,k,j)),[length(lat)*length(lon),1])/10);
            for m = 1:length(LON)
                for n = 1:length(LAT)
                    if ~isnan(usepercentile)
                        Dint(1,n,k,j) = 10*log10(prctile(Dall(pidx{1,n}),usepercentile,"omitnan"));
                    else
                        Dint(1,n,k,j) = 10*log10(mean(Dall(pidx{1,n}),"omitnan"));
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
% clear and swap
D = DAT;
lat = LAT;
t = TME;
f = f0;
clear DAT LAT TME


%% divide into time bins
if ~isnan(twindow)
    for i = 1:size(D,2) % latitude bins
        if twindow == 0 % aggregate over all times
            if i == 1
                % initialize the new spectra
                newD = nan([size(D,1:3),1]);
            end
            % compute average / percentile
            if ~isnan(usepercentile)
                newD(:,i,:,:) = 10*log10(prctile(10.^(D(:,i,:,:)/10),usepercentile,4));
            else
                newD(:,i,:,:) = 10*log10(mean(10.^(D(:,i,:,:)/10),4,"omitnan"));
            end
            if i == size(D,2) % final update
                newt = mean(t,"omitnan");
            end
            % make plot for that spectra
            if makeplots
                tmpD = squeeze(D(:,i,:,:)); % now of dims Nfreq x Ntime
                tmpf = ones(size(tmpD)).*f;
                hf = figure; ha = axes(hf);
                histogram2(ha,1./tmpf,tmpD,'DisplayStyle','tile',...
                    'ShowEmptyBins','on','EdgeColor','none');
                ha.Title.String = ['time bin 1 of 1; lat bin ',num2str(i),' of ',num2str(length(lat))];
                ha.XLabel.String = 'Period (s)';
                ha.YLabel.String = 'Decibels';
                cb = colorbar;
                cb.Label.String = 'Counts';
                hold(ha,'on');
                errorbar(ha,1./f,squeeze(newD(:,i,:,:)),...
                    std(tmpD,[],2,"omitnan"),...
                    'Color',[0.6350 0.0780 0.1840],'LineWidth',1.5);
                bookfonts_TNR;
                fstr = [c_output,'plots/t1_l',num2str(i),'.pdf'];
                exportgraphics(gcf,fstr,'ContentType','vector','BackgroundColor','none');
                %savefig([c_output,'plots/t1_l',num2str(i)],hf.Number,'pdf');
                close(hf);
            end
        else % redo time stepping
            if i == 1
                % window time
                tbins = linspace(min(t),max(t),ceil(range(t)/twindow)+1); % edges
                % initialize the new spectra
                newD = nan([size(D,1:3),length(tbins)-1]);
            end
            for j = 2:length(tbins) % loop
                % get times of interest
                tidx = find((tbins(j-1) <= t) & (t <= tbins(j)));
                tmpdat = 10.^(D(:,i,:,tidx)/10); % take out of log
                % compute average / percentile
                if ~isnan(usepercentile)
                    newD(:,i,:,j-1) = 10*log10(percentile(tmpdat,usepercentile,4));
                else
                    newD(:,i,:,j-1) = 10*log10(mean(tmpdat,4,"omitnan"));
                end
                % make plot for that spectra
                if makeplots
                    tmpD = squeeze(10*log10(tmpdat)); % now of dims Nfreq x Ntime
                    tmpf = ones(size(tmpD)).*f;
                    hf = figure; ha = axes(hf);
                    histogram2(ha,1./tmpf,tmpD,'DisplayStyle','tile',...
                        'ShowEmptyBins','on','EdgeColor','none');
                    ha.Title.String = ['time bin ',num2str(j-1),' of ',num2str(length(tbins)-1),...
                        '; lat bin ',num2str(i),' of ',num2str(length(lat))];
                    ha.XLabel.String = 'Period (s)';
                    ha.YLabel.String = 'Decibels';
                    cb = colorbar;
                    cb.Label.String = 'Counts';
                    hold(ha,'on');
                    errorbar(ha,1./f,squeeze(newD(:,i,:,j-1)),...
                        std(tmpD,[],2,"omitnan"),...
                        'Color',[0.6350 0.0780 0.1840],'LineWidth',1.5);
                    bookfonts_TNR;
                    fstr = [c_output,'plots/t',num2str(j-1),'_l',num2str(i),'.pdf'];
                    exportgraphics(gcf,fstr,'ContentType','vector','BackgroundColor','none');
                    %savefig([c_output,'plots/t1_l',num2str(i)],hf.Number,'pdf');
                    close(hf);
                end
            end
            newt = tbins(1:end-1)+twindow/2;
            % if i == size(D,2) % do the final time update
            %     t = tbins(1:end-1)+twindow/2;
            % end
            % make plot of time evolution
            sqD = squeeze(newD(:,i,:,:));
            meanD = 10*log10(median(10.^(sqD/10),1));
            hf = figure; ha = axes(hf);
            plot(ha,newt,meanD,'k'); datetick(ha,'x');
            ha.Title.String = ['average power in all time bins for lat bin ',num2str(i),' of ',num2str(length(lat))];
            ha.XLabel.String = 'Year';
            ha.YLabel.String = 'Decibels';
            savefig([c_output,'plots/tall_l',num2str(i)],hf.Number,'pdf');
            close(hf);
            % make plot of time change for each band relative
            Nbands = 10;
            fidx = round(linspace(1,length(f),Nbands));
            ratD = (10.^(sqD/10))./median(10.^(sqD/10),2);
            hf = figure; ha = axes(hf);
            plot(ha,newt,ratD(fidx,:)); datetick(ha,'x');
            legend(num2str(1./f(fidx)));
            ha.Title.String = ['relative power in all time bins for lat bin ',num2str(i),' of ',num2str(length(lat))];
            ha.XLabel.String = 'Year';
            ha.YLabel.String = 'Ratio';
            savefig([c_output,'plots/tall_l',num2str(i),'_ratio'],hf.Number,'pdf');
            close(hf);
            % make plot of best fitting slope as function of freq/period
            slps = nan(length(f),1);
            for j = 1:length(f)
                p = polyfit(year(newt),ratD(j,:),1);
                slps(j) = p(1)*100; % convert to % relative to the median / yr
            end
            hf = figure; ha = axes(hf);
            plot(ha,1./f,slps,'k'); 
            ha.Title.String = ['relative power increase with period for lat bin ',num2str(i),' of ',num2str(length(lat))];
            ha.XLabel.String = 'Period (s)';
            ha.YLabel.String = '% relative to median / yr increase';
            savefig([c_output,'plots/tall_l',num2str(i),'_increase'],hf.Number,'pdf');
            close(hf);
        end
    end
    t = newt;
    D = newD;  % update
end

%% make a lat vs freq plot if data is there
if length(lat)>1
    % plot lat dependent stuff
    hf = figure;
    ha = axes(hf);
    imagesc(1 ./f,lat,fliplr(squeeze(newD)));
    ha.YDir = 'normal';
    xlabel('Period (s)'); ylabel('Latitude');
    title('Latitudinal Variation of WW3 Spectra');
    cb = colorbar(); cb.Label.String = 'Wave Height Power (dB)';
    bookfonts_TNR;
    exportgraphics(hf,[c_output,'plots/latfreqmap.pdf'],'ContentType','vector','BackgroundColor','none');
    
    hf = figure; ha = axes(hf);
    subplot(2,1,1);
    plot(lat,mean(squeeze(newD),2,'omitnan'),'k-','LineWidth',1.5);
    xlabel('Latitude'); ylabel('Power (dB)');
    title('Latitudinal Variation');
    bookfonts_TNR;
    subplot(2,1,2);
    plot(1 ./f,mean(squeeze(newD),1,'omitnan'),'k-','LineWidth',1.5);
    xlabel('Period (s)'); ylabel('Power (dB)');
    title('Period Variation');
    bookfonts_TNR;
    exportgraphics(hf,[c_output,'plots/latfreqlines.pdf'],'ContentType','vector','BackgroundColor','none');

    % plot the lat dependent stuff on a linear scale
    hf = figure;
    ha = axes(hf);
    imagesc(1 ./f,lat,fliplr(10.^(squeeze(newD)/10)));
    ha.YDir = 'normal';
    xlabel('Period (s)'); ylabel('Latitude');
    title('Latitudinal Variation of WW3 Spectra');
    cb = colorbar(); cb.Label.String = 'Wave Height Power';
    bookfonts_TNR;
    exportgraphics(hf,[c_output,'plots/latfreqmaplin.pdf'],'ContentType','vector','BackgroundColor','none');
    
    hf = figure; ha = axes(hf);
    subplot(2,1,1);
    plot(lat,mean(10.^(squeeze(newD)/10),2,'omitnan'),'k-','LineWidth',1.5);
    xlabel('Latitude'); ylabel('Power');
    title('Latitudinal Variation');
    bookfonts_TNR;
    subplot(2,1,2);
    plot(1 ./f,mean(10.^(squeeze(newD)/10),1,'omitnan'),'k-','LineWidth',1.5);
    xlabel('Period (s)'); ylabel('Power');
    title('Period Variation');
    bookfonts_TNR;
    exportgraphics(hf,[c_output,'plots/latfreqlineslin.pdf'],'ContentType','vector','BackgroundColor','none');

    % plot the lat dependent stuff with summing instead of averaging
    hf = figure; ha = axes(hf);
    subplot(2,1,1);
    plot(lat,sum(10.^(squeeze(newD)/10),2,'omitnan'),'k-','LineWidth',1.5);
    xlabel('Latitude'); ylabel('Power');
    title('Latitudinal Variation');
    bookfonts_TNR;
    subplot(2,1,2);
    plot(1 ./f,sum(10.^(squeeze(newD)/10),1,'omitnan'),'k-','LineWidth',1.5);
    xlabel('Period (s)'); ylabel('Power');
    title('Period Variation');
    bookfonts_TNR;
    exportgraphics(hf,[c_output,'plots/latfreqlineslinsum.pdf'],'ContentType','vector','BackgroundColor','none');
end

%% save data
save([c_output,'spectras.mat'],'D','lat','f','t','-mat','-v7.3');
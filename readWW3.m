% readWW3.m
% This code written based on main_force_stf -> compute_force ->
% reads_wave_model -> site_effect_Rayleigh in SM_PNAS_2020 workflow.
%
% It grabs data from WW3 ncdf files and spits out the PSD information for a
% given depth. Scaling and depth correction is applied. Trimming in lat/lon
% is also available if desired.
%
% Data is from WW3 ftp here: ftp://ftp.ifremer.fr/ifremer/ww3/HINDCAST/ 
% Data is retrieved using FileZilla for stable ftp client connection
%
% Thomas Lee
% January 14, 2025
%
% Last modified: June 2025
% Added support for observers in the water column (independent of crustal
% properties and dependent on the amplitude of the resonant pressure waves
% in the water column. Bathymetry map also added.
%
% Last modified: August 2026
% changed correction (cc) to be squared based on option (for example when
% using power)
% 

%% setup
close all
clear all

%% settings
user_str = '/Users/thomaslee/';
% c_data_in = [user_str,'Downloads/WW3_2021_23/',... 
%     'GLOBAL05_2021_T700_REF102040/']; % ww3 net cdf directory
% c_data_in = [user_str,'Downloads/WW3_2021_23/new/']; % ww3 net cdf directory (new version 20240212)
%c_data_in = [user_str,'Downloads/WW3_2021_23/test_ef/']; % ww3 net cdf directory (new version 20240212)
c_data_in = ['/Volumes/WW3/P2L/']; % ww3 net cdf directory (new version 20240212)
%startfile = ['CCI_WW3-GLOB-30M_200601_ef.nc']; % file to start with (going alphabetically) (empty to ignore)
%startfile = ['CCI_WW3-GLOB-30M_202101_p2l.nc'];
startfile = ['CCI_WW3-GLOB-30M_202101_p2l.nc'];
%startfile = [];
c_data_out = [user_str,'Desktop/WW3_OUT_MED_202101_202603_P2L_1500_sq_tempupdate/']; % mat directory
% varofint = 'p2l'; % p2l or ef, if ef, no bathymetric correction is to be made, as everything is surface
varofint = 'p2l';
corrbath = true; % only for secondary correction (e.g., P2L)
depth = NaN; % only if corrbath
% depth = 1500; % in m; make NaN to use bathymetry
observerdepth = 1500; % make NaN to use seafloor, otherwise set observation depth
c_bathy = [user_str,'Research/GEBCO_Bathymetry/gebco_2024/GEBCO_2024.nc'];
    % this is a ncdf file from gebco
bathydecfactor = 60; % GEBCO is originally 86400*43200 for globe
% % for referencing only a certain area
% minlat = NaN;
minlat = 34.8; % in degrees, leave as NaN to use global (this for med)
minlon = -5.3;
maxlat = 44.9;
maxlon = 12.5;
% minlat = 10.196676; % this for north atlantic (http://bboxfinder.com/#0.000000,0.000000,0.000000,0.000000)
% minlon = -84.232864;
% maxlat = 76.624302;
% maxlon = 30.518646;
stplat = NaN; % bin step size in deg for latitude, make NaN to leave default
stplon = NaN; % same for longitude
% for time sampling
stime = datenum(2021,1,1); % start time cutoff (set to NaN to ignore)
etime = datenum(2026,1,1); % end time cutoff
%dtime = datenum(0,0,1); % time steps; make NaN to use default
dtime = NaN;
% energy and units handling (relevant only for p2l)
flatearth = false; % need this for properly characterizing energy on earth, 
                    % not for small patch or non SPECFEM things or plotting
outputtype = 'presspsd'; % 'forcepsd' 'presspsd' or 'press'; this is ignored for ef data
unitoverride = true; % set this true to ignore the output units and assume its log10(Pa2 m2 s + 1e-12)
dbout = true; % set true to output the data in decibels
squarecc = true;
% plotting settings
bathymap = true; % only works if using bathymetric correction
plotstep = 6; % in units of dtifilesme
makeanim = false; 
%animfreq = [0.1,0.2,0.3,0.5,1];
animfreq = [1/10,1/5,1/3,1/2];
animcboudns = [];
animcbounds = [-110,-10]; % empty to use default, otherwise use something

%% check output
if ~isfolder(c_data_out)
    mkdir(c_data_out)
end

%% load coast data
% load coast
load([user_str,'Research/mermaid/coast.mat']);
clat = lat; clon = lon; 
clear lat lon;

%% prepare depth correction from (Longuet-Higgins, 1950) 
betas=2800;   % shear wave velocity of rocks (as given by Longuet-Higgins, 1950)
c1=[
0 0.191
0.1 0.206
0.48 0.368
0.63 0.565
0.72 0.728
0.77 0.837
0.82 0.894
0.85 0.908
0.89 0.890
0.92 0.857
0.99 0.759
1.06 0.649
1.13 0.542
1.22 0.444
1.33 0.355
1.48 0.276
1.68 0.205
1.99 0.139
2.59 0.078
3.23 0.049
3.87 0.034
4.87 0.021
5.31 0.017
5.92 0.014];
c2=[
0 0
1.01 0.00001
1.03 0.038
1.04 0.076
1.06 0.108
1.09 0.141
1.14 0.168
1.20 0.178
1.28 0.180
1.36 0.177
1.46 0.173
1.58 0.170
1.72 0.172
1.86 0.180
1.98 0.194
2.39 0.318
2.58 0.418
2.70 0.454
2.80 0.448
2.89 0.421
2.97 0.386
3.06 0.351
3.14 0.316
3.33 0.256
3.54 0.206
3.79 0.165
4.09 0.131
4.47 0.101
4.99 0.076
5.73 0.054
6.96 0.034];
c3=[
0 0
2.83 0.0
2.84 0.036
2.86 0.070
2.88 0.098
2.91 0.126
2.97 0.151
3.04 0.163
3.11 0.166
3.21 0.165
3.32 0.163
3.44 0.162
3.58 0.164
3.73 0.171
3.86 0.184
4.30 0.280
4.53 0.331
4.69 0.330
4.83 0.305
4.96 0.275
5.09 0.245
5.22 0.218
5.36 0.194
5.67 0.154
6.02 0.123
];
c4=[
0 0
4.64 0.0 
4.65 0.031
4.67 0.065
4.69 0.090
4.73 0.115
4.80 0.138
4.87 0.150
4.95 0.155
5.05 0.156
5.17 0.155
5.30 0.154
5.44 0.157
5.60 0.164
5.73 0.175
6.21 0.250
];
% interpolation
x1=c1(:,1); y1=c1(:,2);
xc1=[x1(1):0.01:x1(end)]';
yc1 = interp1(x1,y1,xc1,'linear');
x2=c2(:,1); y2=c2(:,2);
xc2=[x2(1):0.01:x2(end)]';
yc2 = interp1(x2,y2,xc2,'linear');
x3=c3(:,1); y3=c3(:,2);
xc3=[x3(1):0.01:x3(end)]';
yc3 = interp1(x3,y3,xc3,'linear');
x4=c4(:,1); y4=c4(:,2);
xc4=[x4(1):0.01:x4(end)]';
yc4 = interp1(x4,y4,xc4,'linear');

%% read bathymetry if we're doing that
if corrbath
    if isnan(depth)
        disp('Info for bathyr file is:')
        ncdisp(c_bathy)
        % get varnames and add to Ctmp struct
        Btmp = ncinfo(c_bathy);
        % get data
        blat = ncread(c_bathy,'lat');
        blon = ncread(c_bathy,'lon'); 
        bathy0 = ncread(c_bathy,'elevation');
        % filter down to one area
        if sum(isnan([minlat,minlon,maxlat,maxlon]))==0
            bloni = find((minlon <= blon) & (blon <= maxlon));
            blati = find((minlat <= blat) & (blat <= maxlat));
            blat = blat(blati); blon = blon(bloni);
            bathy0 = bathy0(bloni,blati);
        end
        % make map                
        if bathymap
            figure; ha = axes;
            imagesc(blon,blat,bathy0');
            demcmap(bathy0(:));
            ha.YDir = 'normal';
            colorbar();
            hold(ha,'on');
            plot(clon,clat,'w');
            xlim([min(blon),max(blon)]);
            ylim([min(blat),max(blat)]);
            title('Bathymetry');
            bookfonts_TNR(14);
            savefig([c_data_out,'bathymap'],gcf().Number,'pdf');
        end
        % decimate
        if bathydecfactor>1
            blati = round(linspace(1,length(blat),round(length(blat)/bathydecfactor)));
            bloni = round(linspace(1,length(blon),round(length(blon)/bathydecfactor)));
            blat = blat(blati); blon = blon(bloni);
            bathy0 = bathy0(bloni,blati);
        end
        % mesh
        [Mblat,Mblon] = meshgrid(blat,blon);
    end
end

%% read directory
files = dir(c_data_in);
% get only p2l files
gidx = cellfun(@length,{files.name}) > 5;
files = files(gidx);
endstr = [varofint,'.nc'];
gidx = cellfun(@(c) strcmpi(c((end-length(endstr)+1):end),endstr),{files.name});
files = files(gidx);
gidx = cellfun(@(c) strcmpi(c(1:3),'CCI'),{files.name});
files = files(gidx);
% check start file
if ~isempty(startfile)
    sidx = find(cellfun(@(c) strcmpi(c,startfile),{files.name}));
    gidx = sidx:length(files);
    files = files(gidx);
end

%% loop over and read files (Get p2l var)
% initialize text of bad files
fileID = fopen([c_data_out,'badfiles.txt'],'w');
%parfor i = 1:length(files)
bathyanimplotsdone = false; % switch for making plots
for i = 1:length(files)
    % get file name
    disp(['Getting File: ',files(i).folder,'/',files(i).name]);
    c_ncfile = [files(i).folder,'/',files(i).name];
    % print file info
    disp('Info for file is:')
    try
        ncdisp(c_ncfile)
        success = 1;
    catch ME
        disp([datestr(datetime('now')),' - Problem with: ',c_ncfile])
        warning(ME.message)
        fprintf(fileID,'%s \n','c_ncfile');
        success = 0;
    end

    if success
        
        % get varnames and add to Ctmp struct
        Ctmp = ncinfo(c_ncfile);
    
        %% get data
        % define start time
        t0 = datenum(1990,1,1);
        % get time freq and pos
        t = t0 + ncread(c_ncfile,'time');
        f = ncread(c_ncfile,'f');
        lon = ncread(c_ncfile,'longitude'); 
        lat = ncread(c_ncfile,'latitude');
        % get the right variable of interest
        vidx = find(cellfun(@(c) strcmpi(c,varofint),{Ctmp.Variables.Name}));
        % save scale factor and unitstring (Scale factor should be automatically removed
        scidx = find(cellfun(@(c) strcmpi(c,'scale_factor'),{Ctmp.Variables(vidx).Attributes.Name}));
        uidx = find(cellfun(@(c) strcmpi(c,'units'),{Ctmp.Variables(vidx).Attributes.Name}));
        scalefact = Ctmp.Variables(vidx).Attributes(scidx).Value;
        unitstr = Ctmp.Variables(vidx).Attributes(uidx).Value;
        % add to D
        D = ncread(c_ncfile,varofint); % indexed as lon, lat, f, t
    
        %% trim down spatially if needed
        if sum(isnan([minlat,minlon,maxlat,maxlon]))==0
            lonidx = find((minlon <= lon) & (lon <= maxlon));
            latidx = find((minlat <= lat) & (lat <= maxlat));
            D = D(lonidx,latidx,:,:);
            lon = lon(lonidx);
            lat = lat(latidx);
        end
        % resample longitude if needed
        if ~isnan(stplon)
            % generate edges of new bins
            newlon = linspace(min(lon),max(lon),ceil(range(lon)/stplon)+1);
            % initialize new version
            Dnew = nan([length(newlon)-1 size(D,2:4)]);
            % loop over bins
            for j = 2:length(newlon)
                % get longitude indices
                lonidx = find((newlon(j-1) <= lon) & (lon <= newlon(j)));
                % average (break up by lat so we don't crash matlab)
                for ii = 1:length(lat)
                    tmpD = D(lonidx,ii,:,:);
                    Dnew(j-1,ii,:,:) = log10(mean(10.^tmpD,1,"omitnan"));
                end
            end
            D = Dnew;
            lon = newlon(1:end-1)+mean(diff(newlon))/2; % centers of bins
             clear Dnew % free up memory
        end
        % resample latitude if needed
        if ~isnan(stplat)
            % generate edges of new bins
            newlat = linspace(min(lat),max(lat),ceil(range(lat)/stplat)+1);
            % initialize new version
            Dnew = nan([length(lon) length(newlat)-1 size(D,3:4)]);
            % loop over bins
            for j = 2:length(newlat)
                % get longitude indices
                latidx = find((newlat(j-1) <= lat) & (lat <= newlat(j)));
                % average (break up by lat so we don't crash matlab)
                for ii = 1:length(lat)
                    tmpD = D(ii,latidx,:,:);
                    Dnew(ii,j-1,:,:) = log10(mean(10.^tmpD,2,"omitnan"));
                end
            end
            D = Dnew;
            lat = newlat(1:end-1)+mean(diff(newlat))/2; % centers of bins
            clear Dnew % free up memory
        end
    
        %% trim down temporally if needed
        if sum(isnan([stime,etime]))==0
            tidx = find((stime <= t) & (t <= etime));
            D = D(:,:,:,tidx);
            t = t(tidx);
        end
        if ~isempty(D)
            % resample if dtime is set
            if ~isnan(dtime)
                % generate edges of new bins
                newt = linspace(min(t),max(t),ceil(range(t)/dtime)+1);
                % initialize new version
                Dnew = nan([size(D,1:3) length(newt)]);
                % loop over bins
                for j = 2:length(newt)
                    % get longitude indices
                    tidx = find((newt(j-1) <= t) & (t <= newt(j)));
                    % average (break up by something (biggest thing) so we don't crash matlab)
                    [~, maxidx] = max(size(D,1:3));
                    switch maxidx
                        case 1 % loop over lon
                            for ii = 1:length(lon)
                                tmpD = D(ii,:,:,tidx);
                                Dnew(ii,:,:,j-1) = log10(mean(10.^tmpD,4,"omitnan"));
                            end
                        case 2 % loop over lat
                            for ii = 1:length(lat)
                                tmpD = D(:,ii,:,tidx);
                                Dnew(:,ii,:,j-1) = log10(mean(10.^tmpD,4,"omitnan"));
                            end
                        case 3 % loop over frequency
                            for ii = 1:length(f)
                                tmpD = D(:,:,ii,tidx);
                                Dnew(:,:,ii,j-1) = log10(mean(10.^tmpD,4,"omitnan"));
                            end
                        otherwise
                            error('Something went wrong trying to find the most-populated data-axis')
                    end
                end
                D = Dnew;
                t = newt(1:end-1)+mean(diff(newt))/2; % centers of bins
                clear Dnew % free up memory
            end
            
            %% perform scaling and conversion to pressure
            if strcmpi('p2l',varofint)
                % take care of units
                if strcmpi('log10(Pa2 m2 s+1E-12)',unitstr)
                    % D=exp(log(10).*D.*scalefact)-(1E-12-1E-16); % from lucia (this
                    % doesn't work since it uses the scale and makes everything close
                    % to zero then exponentiates to make everything close to 1) with
                    % variation <1% i.e., tiny when measured in db 
                    % [update: this is because the ncread routine is applying scaling
                    % already! (20240212)]
                    % 
                    % this is what ivy does in https://github.com/sirpipat/MERMAID_buffer/blob/master/p2l2psd.m
                    % D = 10 .^ D; % remove log
                    % D = D * 1e12; % multiply 1E12 to remove +1E-12 in the unit
                    % D = D * scalefact^2; % multiply (4E-4)^2 to remove a scale factor associated with the pressure
                    % this is also probably wrong, since the multiplication by 1e12
                    % should be a subtraction of 1e-12 and the scale factor change is
                    % not needed.... (pers. comm. Fabrice Ardhuin 20240212)
                    %
                    % finally, this should be the proper way!
                    D = (10 .^D) - (1E-12);
                    disp('Original unit is log10(Pa2 m2 s+1E-12), converted to Pa2 m2 s');
                elseif unitoverride
                    warning(['Units do not match! Units given are: ',unitstr]);
                    D = (10 .^D) - (1E-12);
                else
                    disp('Units do not match! Check ''unitstr''');
                    keyboard
                end
                % get frequencies / steps
                f = 2*f; % convert to seismic freq
                xfr = exp(log(f(end)/f(1)) / (length(f)-1));  % determines the xfr geometric progression factor
                df = f*0.5*(xfr-1/xfr); % frequency intervals in wave model times 2 (1/s)
                % surface computation of a single element (dS)
                delta_phi=0.5; % ocean wave model discretization en degre
                delta_lamb=0.5; % ocean wave model discretization en degre
                % convert
                R_E=6371000.; 
                pressure = nan(size(D));
                for ii=1:length(lat)
                    for jj=1:length(lon)
                        if flatearth
                            surftmp=(R_E^2)*delta_phi.*(pi/180).*delta_lamb.*(pi/180); % this is in m2
                        else
                            surftmp=(R_E^2)*sin(pi/180*(90-lat(ii)))*delta_phi.*(pi/180).*delta_lamb.*(pi/180);
                        end
                        for iff = 1:length(f)
                            switch outputtype
                                case 'forcepsd'
                                    D(jj,ii,iff,:)=(2*pi).^2*(2.*D(jj,ii,iff,:).*surftmp); % units of N2 s (N2 Hz-1)
                                    if iff==1
                                        disp('Writing out units of N2 Hz-1 for force PSD');
                                    end
                                case 'presspsd'
                                    D(jj,ii,iff,:)=(2*pi).^2*(2.*D(jj,ii,iff,:)./surftmp); % units of Pa2 s (Pa2 Hz-1) 
                                    if iff==1
                                        disp('Writing out units of Pa2 Hz-1 for pressure PSD');
                                    end
                                case 'pressure'
                                    D(jj,ii,iff,:)=2*pi*sqrt(2*D(jj,ii,iff,:).*df(iff)./surftmp); % units of Pa
                                    if iff==1
                                        disp('Writing out units of Pa for pressure');
                                    end
                                otherwise
                                    error('''outputtype'' variable not recognized!')
                            end
                        end
                    end
                end
            elseif strcmpi('ef',varofint)
                % things are currently in units of log(m2 s) do we need to do anything?
                D = (10 .^D) - (1E-12);
                disp('Original unit is log10(m2 s+1E-12), converted to m2 s (m2/Hz)');
            else
                disp('''varofint'' not recognized!')
            end
        
            %% perform depth correction
            if corrbath
                % get depth map
                if ~isnan(depth) % use constant
                    bathy = ones(length(lon),length(lat)) * depth;
                else
                    % interpolate over lat and lon
                    [Mlat,Mlon] = meshgrid(lat,lon);
                    bathy = interp2(Mblat,Mblon,double(bathy0),Mlat,Mlon);
                    % flip it
                    bathy = -bathy;
                    % check with 
                    % surf(Mlon,Mlat,bathy,'EdgeColor','none')
                end
                % get coefficients at the right frequency and ocean depth
                for j = 1:length(f)
                    sig=2*pi*f(j);
                    omega = 2.*sig;                           % omega: seismic angular freq
                    % correct
                    if ~isnan(observerdepth)
                        % apply correction from Longuet-Higgins (eq 176) based on
                        % second order compression wave displacement at depth (but not seafloor)
                        c = 1400; % acoustic speed of water (m/s)
                        h = bathy;% depth of seafloor from bathy in m
                        z = observerdepth; %m
                        cc(:,:,j) = abs(omega.*cos(2.*omega.*(z-h)./c)./cos(2.*omega.*h./c)); % this modified from Eq176
                        % sin and cos switched since pressure varies as a 90deg phase
                        % shift from displacement, but this isn't necessary as the
                        % last part of the expression with phase and time
                        % dependence is dropped to leave only the constant                 
                    else
                        % apply depth correction from (Longuet-Higgins, 1950) (over
                        % freq) for the seafloor
                        xh=omega.*bathy./betas;      % omega_s*h/beta
                        if max(xh)<=min([xc1(end) xc2(end) xc3(end) xc4(end)])
                            c1h = interp1(xc1,yc1,xh,'linear');
                            c2h = interp1(xc2,yc2,xh,'linear');
                            c3h = interp1(xc3,yc3,xh,'linear');
                            c4h = interp1(xc4,yc4,xh,'linear');
                        else % extrapolation case
                            c1h = interp1(xc1,yc1,xh,'pchip','extrap');
                            c2h = interp1(xc2,yc2,xh,'pchip','extrap');
                            c3h = interp1(xc3,yc3,xh,'pchip','extrap');
                            c4h = interp1(xc4,yc4,xh,'pchip','extrap');
                        end
                        % root main squared coefficients
                        cc(:,:,j)=sqrt(c1h.^2+c2h.^2+c3h.^2+c4h.^2); 
                    end
                end
                if ~bathyanimplotsdone % do high-resolution frequency one
                    fplot = linspace(min(f),max(f),500);
                    for j = 1:length(fplot)
                        sig=2*pi*fplot(j);
                        omega = 2.*sig;                           % omega: seismic angular freq
                        % correct
                        if ~isnan(observerdepth)
                            % apply correction from Longuet-Higgins (eq 176) based on
                            % second order compression wave displacement at depth (but not seafloor)
                            c = 1400; % acoustic speed of water (m/s)
                            h = bathy;% depth of seafloor from bathy in m
                            z = observerdepth; %m
                            cchr(:,:,j) = abs(omega.*cos(2.*omega.*(z-h)./c)./cos(2.*omega.*h./c)); % this modified from Eq176
                            % sin and cos switched since pressure varies as a 90deg phase
                            % shift from displacement, but this isn't necessary as the
                            % last part of the expression with phase and time
                            % dependence is dropped to leave only the constant
                            % do it for stepped bathy for plotting
                            % hp = linspace(0,...
                            %     max(bathy,[],"all","omitnan"),10);
                            hp = [1000, 2000, 3000, 4000];
                            bathyplot = hp; % THIS IS NOT USELESS. IT IS FOR PLOTTING!
                            ccplothr(:,j) = abs(omega.*cos(2.*omega.*(z-hp)./c)./cos(2.*omega.*hp./c));
                            % do it for pseudospect
                            hps = linspace(0,...
                                max(bathy,[],"all","omitnan"),200);
                            ccplotps(:,j) = abs(omega.*cos(2.*omega.*(z-hps)./c)./cos(2.*omega.*hps./c));
                        else
                            % apply depth correction from (Longuet-Higgins, 1950) (over
                            % freq) for the seafloor
                            xh=omega.*bathy./betas;      % omega_s*h/beta
                            if max(xh)<=min([xc1(end) xc2(end) xc3(end) xc4(end)])
                                c1h = interp1(xc1,yc1,xh,'linear');
                                c2h = interp1(xc2,yc2,xh,'linear');
                                c3h = interp1(xc3,yc3,xh,'linear');
                                c4h = interp1(xc4,yc4,xh,'linear');
                            else % extrapolation case
                                c1h = interp1(xc1,yc1,xh,'pchip','extrap');
                                c2h = interp1(xc2,yc2,xh,'pchip','extrap');
                                c3h = interp1(xc3,yc3,xh,'pchip','extrap');
                                c4h = interp1(xc4,yc4,xh,'pchip','extrap');
                            end
                            % root main squared coefficients
                            cchr(:,:,j)=sqrt(c1h.^2+c2h.^2+c3h.^2+c4h.^2); 
                            % do it for stepped bathy for plotting
                            bathyplot = linspace(0,...
                                max(bathy,[],"all","omitnan"),10);
                            xhp=omega.*bathyplot./betas;      % omega_s*h/beta
                            if max(xhp)<=min([xc1(end) xc2(end) xc3(end) xc4(end)])
                                c1h = interp1(xc1,yc1,xhp,'linear');
                                c2h = interp1(xc2,yc2,xhp,'linear');
                                c3h = interp1(xc3,yc3,xhp,'linear');
                                c4h = interp1(xc4,yc4,xhp,'linear');
                            else % extrapolation case
                                c1h = interp1(xc1,yc1,xhp,'pchip','extrap');
                                c2h = interp1(xc2,yc2,xhp,'pchip','extrap');
                                c3h = interp1(xc3,yc3,xhp,'pchip','extrap');
                                c4h = interp1(xc4,yc4,xhp,'pchip','extrap');
                            end
                            ccplothr(:,j) = sqrt(c1h.^2+c2h.^2+c3h.^2+c4h.^2);
                            % do it for pseudospect
                            hps = linspace(0,...
                                max(bathy,[],"all","omitnan"),200);
                            xhp=omega.*hps./betas;      % omega_s*h/beta
                            if max(xhp)<=min([xc1(end) xc2(end) xc3(end) xc4(end)])
                                c1h = interp1(xc1,yc1,xhp,'linear');
                                c2h = interp1(xc2,yc2,xhp,'linear');
                                c3h = interp1(xc3,yc3,xhp,'linear');
                                c4h = interp1(xc4,yc4,xhp,'linear');
                            else % extrapolation case
                                c1h = interp1(xc1,yc1,xhp,'pchip','extrap');
                                c2h = interp1(xc2,yc2,xhp,'pchip','extrap');
                                c3h = interp1(xc3,yc3,xhp,'pchip','extrap');
                                c4h = interp1(xc4,yc4,xhp,'pchip','extrap');
                            end
                            ccplotps(:,j) = sqrt(c1h.^2+c2h.^2+c3h.^2+c4h.^2);
                        end
                    end
                    % plot depth correction
                    figure; ha=axes;
                    hold(ha,'on');
                    plot(1 ./fplot,ccplothr,'LineWidth',2);
                    ha.YScale = 'log';
                    ha.XScale = 'log';
                    [~,tmpi] = min(abs(bathy-mean(bathy(bathy>0),"all","omitnan")),[],"all","omitnan");
                    [loni,lati] = ind2sub(size(bathy),tmpi);
                    plot(1 ./fplot,squeeze(cchr(loni,lati,:)),'k','LineWidth',3);
                    title('Depth Correction with Period');
                    xlabel('Period (s)');
                    legend(ha,[num2str(bathyplot');strcat("Average (",num2str(mean(bathy(bathy>=0))),")")],'Location','northwest');
                    ha.Box = true;
                    bookfonts_TNR(16);
                    savefig([c_data_out,'depthresp'],gcf().Number,'pdf');
                    close(gcf);
                    % plot the pseudo spectrogram
                    figure; ha = axes;
                    if ~isnan(observerdepth) % log scale if using observer
                        imagesc(hps,1 ./fplot,log10(ccplotps));
                        cb = colorbar(); cb.Label.String = 'Log Correction';
                    else
                        imagesc(hps,1 ./fplot,ccplotps);
                        cb = colorbar(); cb.Label.String = 'Correction';
                    end
                    ha.YDir = 'normal';
                    %ha.YTickLabels = num2str(round(1 ./ha.YTick)');
                    xlabel('Depth (m)'); ylabel('Period (s)');
                    title('Correction with Bathymetric Depth for a Sensing Depth of 1500m');
                    bookfonts_TNR(16);
                    savefig([c_data_out,'depthresp_pseudospect'],gcf().Number,'pdf');
                    close(gcf);
                    if isnan(depth) % plot maps
                        for ianimfreq = 1:length(animfreq) 
                            if ianimfreq == 1
                                if ~isfolder([c_data_out,'depthrespmaps/'])
                                    mkdir([c_data_out,'depthrespmaps/']);
                                end
                            end
                            [~,ifreq] = min(abs(fplot-animfreq(ianimfreq))); 
                            figure; set(gcf,'Position',[1,1,1500,500]);
                            subplot(1,2,1);%axes;
                            ccdat = cchr(:,:,ifreq).*~isnan(D(:,:,1,1));
                            imagesc(lon,lat,log10(ccdat)');
                            hold on;
                            plot(clon,clat,'w');
                            xlim([min(blon),max(blon)]);
                            ylim([min(blat),max(blat)]);
                            title(['Depth Correction @',num2str(round(1 ./fplot(ifreq))),'s']);
                            cb = colorbar; cb.Label.String = 'Log Coefficient';
                            set(gca,'YDir','normal');
                            bookfonts_TNR(18);
                            subplot(1,2,2);%axes;
                            imagesc(lon,lat,ccdat');
                            hold on;
                            plot(clon,clat,'w');
                            xlim([min(blon),max(blon)]);
                            ylim([min(blat),max(blat)]);
                            title(['Depth Correction @',num2str(round(1 ./fplot(ifreq))),'s']);
                            cb = colorbar; cb.Label.String = 'Linear Coefficient';
                            set(gca,'YDir','normal');
                            bookfonts_TNR(18);
                            savefig([c_data_out,'depthrespmaps/',num2str(animfreq(ianimfreq)),'Hz'],gcf().Number,'pdf');
                            close(gcf)
                        end
                    end
                    bathyanimplotsdone = true;
                end
                % qsquare correction (for example if using power)
                cc = cc.^2;
                % add depth correction
                D = D.*cc;
            end
        
            %% convert to db if needed
            if dbout
                D = 10*log10(D);
                disp('Converting back to dB')
            end
         
          
            %% plot to check or visualize
            if makeanim
                for itime = 1:plotstep:length(t) % 8-step for daily plots on a 3-hour sampling
                    for ianimfreq = 1:length(animfreq) 
                        if itime == 1
                            if ~isdir([c_data_out,num2str(animfreq(ianimfreq)),'Hz/']);
                                mkdir([c_data_out,num2str(animfreq(ianimfreq)),'Hz/']);
                            end
                        end
                        [~,ifreq] = min(abs(f-animfreq(ianimfreq))); 
                        figure;
                        imagesc(lon,lat,D(:,:,ifreq,itime)');
                        if ~isempty(animcbounds)
                            clim(animcbounds);
                        else
                            clim([min(D(:,:,ifreq,itime)',[],"all"), prctile(D(:,:,ifreq,itime)',90,"all")]);
                        end
                        colorbar;
                        xlimtmp = get(gca,'XLim'); ylimtmp = get(gca,'YLim');
                        set(gca,'YDir','normal');
                        title(['PSD @',num2str(f(ifreq)),'Hz ',datestr(t(itime),'yyyymmddTHHMM')]);
                        hold on;
                        plot(clon,clat,'w');
                        set(gca,'XLim',xlimtmp,'YLim',ylimtmp);
                        fname = [c_data_out,num2str(animfreq(ianimfreq)),'Hz/',datestr(t(itime),'yyyymmddTHHMM')];
                        savefig(fname,gcf().Number,'pdf');
                        close gcf
                    end
                end
            end
        
            %% save
            if sum(isnan([minlat,minlon,maxlat,maxlon]))==0 % filtered case
                fnametmp = [c_data_out,varofint,'_',num2str(minlat),'_',num2str(minlon),...
                    'NE_',num2str(maxlat),'_',num2str(maxlon),...
                    datestr(t(1),'yyyymmdd'),'_',...
                    datestr(t(end),'yyyymmdd'),'.mat'];
            else % global case
                fnametmp = [c_data_out,varofint,'_GLOBAL_',...
                    datestr(t(1),'yyyymmdd'),'_',...
                    datestr(t(end),'yyyymmdd'),'.mat'];
            end
            save(fnametmp,'D','lon','lat','f','t','-mat','-v7.3');
            disp(['Saved file as: ',fnametmp]);
        end
    end

end
fclose(fileID);
disp('Done!');


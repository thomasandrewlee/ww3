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

%% setup
close all
clear all

%% settings
% c_data_in = ['/Users/tl7869/Downloads/WW3_2021_23/',... 
%     'GLOBAL05_2021_T700_REF102040/']; % ww3 net cdf directory
c_data_in = ['/Users/tl7869/Downloads/WW3_2021_23/',... 
    'GLOBAL05_2023_T702_REF102040/FIELD_NC/GLOB-30M/']; % ww3 net cdf directory
c_data_out = ['/Users/tl7869/Desktop/WW3_OUT_REF102040/']; % mat directory
corrbath = true; % correct bathymetry
depth = 1500; % in m; make NaN to use bathymetry
c_bathy = '/Users/tl7869/Research/GEBCO_Bathymetry/gebco_2020_ncdf_MED/gebco_2020_n48.374_s27.5525_w-10.886_e28.7084.nc';
    % this is a ncdf file from gebco
minlat = 34.8; % in degrees, leave as NaN to use global
minlon = -5.3;
maxlat = 44.9;
maxlon = 12.5;
flatearth = false; % need this for properly characterizing energy on earth, 
                    % not for small patch or non SPECFEM things or plotting
outputtype = 'presspsd'; % 'forcepsd' 'presspsd' or 'press'
dbout = true; % set true to output the data in decibels
% plotting settings
makeanim = true; 
animfreq = [0.1,0.2,0.3,0.5,1];

%% load coast data
% load coast
load('/Users/tl7869/Research/mermaid/coast.mat');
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
        disp('Info for bathy file is:')
        ncdisp(c_bathy)
        % get varnames and add to Ctmp struct
        Btmp = ncinfo(c_bathy);
        % get data
        blat = ncread(c_bathy,Btmp.Variables(1).Name);
        blon = ncread(c_bathy,Btmp.Variables(2).Name); 
        bathy0 = ncread(c_bathy,Btmp.Variables(3).Name);
        % mesh
        [Mblat,Mblon] = meshgrid(blat,blon);
    end
end

%% read directory
files = dir(c_data_in);
% get only p2l files
gidx = cellfun(@length,{files.name}) > 5;
files = files(gidx);
gidx = cellfun(@(c) strcmpi(c(end-5:end),'p2l.nc'),{files.name});
files = files(gidx);

%% loop over and read files (Get p2l var)
for i = 1:length(files)
    % get file name
    c_ncfile = [files(i).folder,'/',files(i).name];
    % print file info
    disp('Info for file is:')
    ncdisp(c_ncfile)

    % get varnames and add to Ctmp struct
    Ctmp = ncinfo(c_ncfile);

    %% get data
    % define start time
    t0 = datenum(1990,1,1);
    t = t0 + ncread(c_ncfile,Ctmp.Variables(4).Name);
    f = ncread(c_ncfile,Ctmp.Variables(3).Name);
    lon = ncread(c_ncfile,Ctmp.Variables(1).Name); 
    lat = ncread(c_ncfile,Ctmp.Variables(2).Name);
    % save scale factor and unitstring
    scalefact = Ctmp.Variables(7).Attributes(5).Value;
    unitstr = Ctmp.Variables(7).Attributes(3).Value;
    % add to D
    D = ncread(c_ncfile,Ctmp.Variables(7).Name); % indexed as lon, lat, f, t

    %% trim down if needed
    if sum(isnan([minlat,minlon,maxlat,maxlon]))==0
        lonidx = find((minlon <= lon) & (lon <= maxlon));
        latidx = find((minlat <= lat) & (lat <= maxlat));
        D = D(lonidx,latidx,:,:);
        lon = lon(lonidx);
        lat = lat(latidx);
    end
    
    %% perform scaling and conversion to pressure
    % take care of units
    if strcmpi('log10(Pa2 m2 s+1E-12)',unitstr)
        % D=exp(log(10).*D.*scalefact)-(1E-12-1E-16); % from lucia (this
        % doesn't work since it uses the scale and makes everything close
        % to zero then exponentiates to make everything close to 1) with
        % variation <1% i.e., tiny when measured in db
        % 
        % this is what ivy does in https://github.com/sirpipat/MERMAID_buffer/blob/master/p2l2psd.m
        D = 10 .^ D; % remove log
        D = D * 1e12; % multiply 1E12 to remove +1E-12 in the unit
        D = D * scalefact^2; % multiply (4E-4)^2 to remove a scale factor associated with the pressure
        disp('Original unit is log10(Pa2 m2 s+1E-12), converted to Pa2 m2 s');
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
                        disp('Writing out units of N2 Hz-1 for force PSD');
                    case 'presspsd'
                        D(jj,ii,iff,:)=(2*pi).^2*(2.*D(jj,ii,iff,:)./surftmp); % units of Pa2 s (Pa2 Hz-1) 
                        disp('Writing out units of Pa2 Hz-1 for pressure PSD');
                    case 'pressure'
                        D(jj,ii,iff,:)=2*pi*sqrt(2*D(jj,ii,iff,:).*df(iff)./surftmp); % units of Pa
                        disp('Writing out units of Pa for pressure');
                    otherwise
                        error('''outputtype'' variable not recognized!')
                end
            end
        end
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
            % check with 
            % surf(Mlon,Mlat,bathy,'EdgeColor','none')
        end
        % apply depth correction from (Longuet-Higgins, 1950) (over freq)
        for j = 1:length(f)
            % get coefficients at the right frequency and ocean depth
            sig=2*pi*f(j);
            omega = 2.*sig;                           % omega: seismic angular freq
            xh=omega.*bathy./betas;      % omega_s*h/beta
            c1h = interp1(xc1,yc1,xh,'linear');
            c2h = interp1(xc2,yc2,xh,'linear');
            c3h = interp1(xc3,yc3,xh,'linear');
            c4h = interp1(xc4,yc4,xh,'linear');
            % root main squared coefficients
            cc(:,:,j)=sqrt(c1h.^2+c2h.^2+c3h.^2+c4h.^2); 
        end
        % plot depth correction
        if ~isnan(depth) % use constant
            figure;
            plot(f,squeeze(cc(1,1,:)));
            title('Depth Correction with Frequency');
            xlabel('Frequency (Hz)');
            savefig([c_data_out,'depthresp'],gcf().Number,'pdf');
        else
            imagesc(cc(:,:,1));
            disp('If trying to use bathymetry, you need to write the interpolation part of this code. Sorry. -TAL 20250115');
            keyboard
        end
        % add depth correction
        D = D.*cc;
    end

    %% convert to db if needed
    if dbout
        D = 10*log10(D);
    end
 
   
    %% plot to check or visualize
    if makeanim
        for itime = 1:8:length(t) % 8-step for daily plots on a 3-hour sampling
            for ianimfreq = 1:length(animfreq) 
                if itime == 1
                    if ~isdir([c_data_out,num2str(animfreq(ianimfreq)),'Hz/']);
                        mkdir([c_data_out,num2str(animfreq(ianimfreq)),'Hz/']);
                    end
                end
                [~,ifreq] = min(abs(f-animfreq(ianimfreq))); 
                figure;
                imagesc(lon,lat,D(:,:,ifreq,itime)');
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
            fnametmp = [c_data_out,'SW_',num2str(minlat),'_',num2str(minlon),...
            'NE_',num2str(maxlat),'_',num2str(maxlon),...
            datestr(t(1),'yyyymmdd'),'_',...
            datestr(t(end),'yyyymmdd'),'.mat'];
    else % global case
        fnametmp = [c_data_out,'GLOBAL_',...
            datestr(t(1),'yyyymmdd'),'_',...
            datestr(t(end),'yyyymmdd'),'.mat'];
    end
    save(fnametmp,'D','lon','lat','f','t','-mat','-v7.3')

end



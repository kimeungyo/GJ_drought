%% 1. 기본 설정 및 파일 경로 지정
clear; clc; close all;

% GeoTIFF 파일이 저장된 로컬 폴더 경로 (본인 환경에 맞게 수정)
dataDir = "C:\Users\김은교\Documents\MATLAB\rs\발표준비\nvdi_gpm_smap"
periods = {
    '01_PreDrought_2021',   '가뭄 전 (2021.05~07)';
    '02_Drought_2022',      '가뭄기 (2022.05~07)';
    '03_Recovery_2023',     '회복기 (2023.05~07)';
    '04_PostRecovery_2024', '회복기 이후 (2024.05~07)'
};

nPeriods = size(periods, 1);
gpmMeans = zeros(nPeriods, 1);
gpmStds  = zeros(nPeriods, 1);

%% 2. Figure 1: GPM 월평균 강수량 막대그래프
for i = 1:nPeriods
    gpmFile = fullfile(dataDir, [periods{i,1}, '_MonthlyMean_GPM.tif']);
    [gpmData, ~] = readgeoraster(gpmFile);
    gpmData = double(gpmData);
    gpmData(gpmData < 0 | isnan(gpmData)) = NaN; % 결측치 처리
    
    gpmMeans(i) = mean(gpmData(:), 'omitnan');
    gpmStds(i)  = std(gpmData(:), 'omitnan');
end

fig1 = figure('Name', 'GPM Precipitation Comparison', 'Color', 'w', 'Position', [100, 550, 700, 440]);
b = bar(1:nPeriods, gpmMeans, 0.55, 'FaceColor', 'flat');

% 기간별 색상 구분
b.CData = [
    0.20 0.45 0.75;  % 2021 가뭄 전
    0.85 0.25 0.25;  % 2022 가뭄기
    0.30 0.70 0.85;  % 2023 회복기
    0.15 0.60 0.55   % 2024 회복기 이후
];

hold on;
errorbar(1:nPeriods, gpmMeans, gpmStds, 'k', 'LineStyle', 'none', 'LineWidth', 1.2, 'CapSize', 8);

% [수정] 라벨 텍스트 제거 후 핸들(hLine)로 저장 -> 범례(legend)로 깔끔하게 표시
normalGPM = 180.27;
hLine = yline(normalGPM, '--', 'Color', [0.35 0.35 0.35], 'LineWidth', 1.8);

% 막대 상단 수치 텍스트 표시
for i = 1:nPeriods
    text(i, gpmMeans(i) + gpmStds(i) + max(gpmMeans)*0.04, ...
        sprintf('%.1f mm', gpmMeans(i)), ...
        'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'FontSize', 10);
end

set(gca, 'XTick', 1:nPeriods, 'XTickLabel', periods(:,2), 'FontSize', 10);
ylabel('월평균 강수량 (mm/month)', 'FontWeight', 'bold');
title('영산강 중류 평야 기간별 월평균 강수량 (GPM IMERG, 5~7월)', 'FontSize', 12, 'FontWeight', 'bold');
ylim([0, max(gpmMeans + gpmStds) * 1.22]);
grid on; box off;

% 그래프 하단 바깥쪽에 범례 배치 (그래프와 절대 안 겹침)
legend(hLine, sprintf('15년 월별 GPM 평균 (2010–2024: %.1f mm)', normalGPM), ...
    'Location', 'southoutside', 'Orientation', 'horizontal', ...
    'FontSize', 10, 'FontWeight', 'bold', 'Box', 'on');

%% 3. Figure 2: NDVI 및 SMAP 공간 분포 영상 비교 (3행 x 4열)
fig2 = figure('Name', 'NDVI & SMAP Spatial Maps', 'Color', 'w', 'Position', [150, 80, 1250, 780]);
t = tiledlayout(3, 4, 'TileSpacing', 'compact', 'Padding', 'compact');

% 통일된 컬러바 범위 (데이터 분포에 따라 필요시 조정)
climNDVI = [0.2, 0.75];
climSMAP = [0.15, 0.42];

% 컬러맵 정의 (NDVI: 갈색->노랑->초록, SMAP: 빨강->노랑->하늘->파랑)
cmapNDVI = interp1([0 0.5 1], [0.55 0.35 0.15; 0.95 0.90 0.40; 0.10 0.55 0.20], linspace(0, 1, 256));
cmapSMAP = flipud(jet(256));

for i = 1:nPeriods
    % --- Row 1: NDVI ---
    ndviFile = fullfile(dataDir, [periods{i,1}, '_MonthlyMean_NDVI.tif']);
    [ndviData, R_ndvi] = readgeoraster(ndviFile);
    ndviData = double(ndviData);
    
    ax1 = nexttile(i);
    imagesc(R_ndvi.LongitudeLimits, R_ndvi.LatitudeLimits, ndviData);
    set(gca, 'YDir', 'normal');
    colormap(ax1, cmapNDVI);
    clim(ax1, climNDVI);
    title(periods{i,2}, 'FontSize', 11, 'FontWeight', 'bold');
    if i == 1, ylabel({'NDVI', '위도 (°N)'}, 'FontWeight', 'bold'); end
    if i == nPeriods
        cb1 = colorbar(ax1); cb1.Label.String = 'NDVI';
    end
    
    % --- Row 2: SMAP Surface (Band 1) ---
    smapFile = fullfile(dataDir, [periods{i,1}, '_MonthlyMean_SMAP.tif']);
    [smapData, R_smap] = readgeoraster(smapFile);
    smapSurf = double(smapData(:,:,1));
    smapRoot = double(smapData(:,:,2));
    
    ax2 = nexttile(i + 4);
    imagesc(R_smap.LongitudeLimits, R_smap.LatitudeLimits, smapSurf);
    set(gca, 'YDir', 'normal');
    colormap(ax2, cmapSMAP);
    clim(ax2, climSMAP);
    if i == 1, ylabel({'SMAP 표층 (0-5cm)', '위도 (°N)'}, 'FontWeight', 'bold'); end
    if i == nPeriods
        cb2 = colorbar(ax2); cb2.Label.String = 'm^3/m^3';
    end
    
    % --- Row 3: SMAP Rootzone (Band 2) ---
    ax3 = nexttile(i + 8);
    imagesc(R_smap.LongitudeLimits, R_smap.LatitudeLimits, smapRoot);
    set(gca, 'YDir', 'normal');
    colormap(ax3, cmapSMAP);
    clim(ax3, climSMAP);
    xlabel('경도 (°E)');
    if i == 1, ylabel({'SMAP 근권역 (0-100cm)', '위도 (°N)'}, 'FontWeight', 'bold'); end
    if i == nPeriods
        cb3 = colorbar(ax3); cb3.Label.String = 'm^3/m^3';
    end
end

title(t, '영산강 중류 농경지 가뭄 단계별 NDVI 및 토양수분(SMAP) 공간 분포 비교', ...
    'FontSize', 13, 'FontWeight', 'bold');

%% Figure 2: NDVI 및 SMAP 표층(sm_surface) 공간 분포 비교 (2행 x 4열)
fig2 = figure('Name', 'NDVI & SMAP Surface Maps', 'Color', 'w', 'Position', [150, 150, 1250, 560]);
t = tiledlayout(2, 4, 'TileSpacing', 'compact', 'Padding', 'compact');

climNDVI = [0.12, 0.9];
climSMAP = [0.15, 0.35];

cmapNDVI = interp1([0 0.5 1], [0.55 0.35 0.15; 0.95 0.90 0.40; 0.10 0.55 0.20], linspace(0, 1, 256));
cmapSMAP = flipud(jet(256));

for i = 1:nPeriods
    % --- Row 1: NDVI ---
    ndviFile = fullfile(dataDir, [periods{i,1}, '_MonthlyMean_NDVI.tif']);
    [ndviData, R_ndvi] = readgeoraster(ndviFile);
    
    ax1 = nexttile(i);
    imagesc(R_ndvi.LongitudeLimits, R_ndvi.LatitudeLimits, double(ndviData));
    set(gca, 'YDir', 'normal');
    colormap(ax1, cmapNDVI);
    clim(ax1, climNDVI);
    title(periods{i,2}, 'FontSize', 11, 'FontWeight', 'bold');
    if i == 1, ylabel({'NDVI', '위도 (°N)'}, 'FontWeight', 'bold'); end
    if i == nPeriods
        cb1 = colorbar(ax1); cb1.Label.String = 'NDVI';
    end
    
    % --- Row 2: SMAP Surface (Band 1만 사용) ---
    smapFile = fullfile(dataDir, [periods{i,1}, '_MonthlyMean_SMAP.tif']);
    [smapData, R_smap] = readgeoraster(smapFile);
    
    ax2 = nexttile(i + 4);
    imagesc(R_smap.LongitudeLimits, R_smap.LatitudeLimits, double(smapData(:,:,1)));
    set(gca, 'YDir', 'normal');
    colormap(ax2, cmapSMAP);
    clim(ax2, climSMAP);
    xlabel('경도 (°E)');
    if i == 1, ylabel({'SMAP 표층 (0-5cm)', '위도 (°N)'}, 'FontWeight', 'bold'); end
    if i == nPeriods
        cb2 = colorbar(ax2); cb2.Label.String = 'm^3/m^3';
    end
end

title(t, '영산강 중류 농경지 가뭄 단계별 NDVI 및 표층 토양수분(SMAP) 비교', ...
    'FontSize', 13, 'FontWeight', 'bold');

%% Figure 2: NDVI 및 SMAP 표층(sm_surface) 공간 분포 비교 (순수 데이터 기반 정량 수치 병기)
fig2 = figure('Name', 'NDVI & SMAP Surface Maps', 'Color', 'w', 'Position', [150, 150, 1250, 580]);
t = tiledlayout(2, 4, 'TileSpacing', 'compact', 'Padding', 'compact');

climNDVI = [0.12, 0.9];
climSMAP = [0.15, 0.35];

cmapNDVI = interp1([0 0.5 1], [0.55 0.35 0.15; 0.95 0.90 0.40; 0.10 0.55 0.20], linspace(0, 1, 256));
cmapSMAP = flipud(jet(256));

baseNDVI = NaN;
baseSMAP = NaN;

for i = 1:nPeriods
    % --- Row 1: NDVI ---
    ndviFile = fullfile(dataDir, [periods{i,1}, '_MonthlyMean_NDVI.tif']);
    [ndviData, R_ndvi] = readgeoraster(ndviFile);
    ndviVal = double(ndviData);
    ndviVal(ndviVal < -1 | ndviVal > 1) = NaN;
    
    meanNDVI = mean(ndviVal(:), 'omitnan');
    stdNDVI  = std(ndviVal(:), 'omitnan');
    if i == 1, baseNDVI = meanNDVI; end
    diffNDVI = (meanNDVI - baseNDVI) / baseNDVI * 100;
    
    ax1 = nexttile(i);
    imagesc(R_ndvi.LongitudeLimits, R_ndvi.LatitudeLimits, ndviVal);
    set(gca, 'YDir', 'normal');
    colormap(ax1, cmapNDVI);
    clim(ax1, climNDVI);
    
    if i == 1
        title({periods{i,2}, sprintf('평균: %.3f (±%.3f)', meanNDVI, stdNDVI)}, 'FontSize', 10.5, 'FontWeight', 'bold');
        ylabel({'NDVI', '위도 (°N)'}, 'FontWeight', 'bold');
    else
        title({periods{i,2}, sprintf('평균: %.3f (%+.1f%%)', meanNDVI, diffNDVI)}, 'FontSize', 10.5, 'FontWeight', 'bold');
    end
    
    if i == nPeriods
        cb1 = colorbar(ax1); cb1.Label.String = 'NDVI';
    end
    
    % --- Row 2: SMAP Surface (Band 1만 사용) ---
    smapFile = fullfile(dataDir, [periods{i,1}, '_MonthlyMean_SMAP.tif']);
    [smapData, R_smap] = readgeoraster(smapFile);
    smapVal = double(smapData(:,:,1));
    smapVal(smapVal <= 0) = NaN;
    
    meanSMAP = mean(smapVal(:), 'omitnan');
    stdSMAP  = std(smapVal(:), 'omitnan');
    if i == 1, baseSMAP = meanSMAP; end
    diffSMAP = (meanSMAP - baseSMAP) / baseSMAP * 100;
    
    ax2 = nexttile(i + 4);
    imagesc(R_smap.LongitudeLimits, R_smap.LatitudeLimits, smapVal);
    set(gca, 'YDir', 'normal');
    colormap(ax2, cmapSMAP);
    clim(ax2, climSMAP);
    
    if i == 1
        title(sprintf('평균: %.3f (±%.3f)', meanSMAP, stdSMAP), 'FontSize', 10, 'FontWeight', 'bold');
        ylabel({'SMAP 표층 (0-5cm)', '위도 (°N)'}, 'FontWeight', 'bold');
    else
        title(sprintf('평균: %.3f (%+.1f%%)', meanSMAP, diffSMAP), 'FontSize', 10, 'FontWeight', 'bold');
    end
    xlabel('경도 (°E)', 'FontSize', 9.5);
    
    if i == nPeriods
        cb2 = colorbar(ax2); cb2.Label.String = 'm^3/m^3';
    end
end

title(t, '영산강 중류 농경지 가뭄 단계별 NDVI 및 표층 토양수분(SMAP) 비교', ...
    'FontSize', 13, 'FontWeight', 'bold');
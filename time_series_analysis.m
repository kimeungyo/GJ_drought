%% 1. 일별 시계열 데이터 로드
clear; clc; close all;

% CSV 파일 경로 (날짜, GPM_precip_mm, SMAP_surface 컬럼 포함 가정)
T = readtable('Yeongsan_Rural_Daily_202101_202308.csv');
dates = datetime(T.date);
precip = T.GPM_precip_mm;
sm = T.SMAP_surface;

% 결측치 선형 보간 및 7일 이동평균(단기 노이즈 제거용)
sm_interp = fillmissing(sm, 'linear');
sm_smooth = movmean(sm_interp, 7);

%% 2. 정상 기준선(2021년 동일 DOY 기준) 및 회복기(2023.04~07) 추출
% 2021년 5~7월 평균을 회복 목표 기준선(Baseline)으로 설정
idx_2021 = (dates >= datetime(2021,5,1)) & (dates <= datetime(2021,7,31));
sm_baseline = mean(sm_interp(idx_2021), 'omitnan');

% 분석 대상 회복 전환 구간 (예: 2023년 5월 4일 ~ 2023년 6월 24일)
idx_rec = (dates >= datetime(2023,5,4)) & (dates <= datetime(2023,6,24));
d_sub = dates(idx_rec);
p_sub = precip(idx_rec);
sm_sub = sm_interp(idx_rec);
sm_sm_sub = sm_smooth(idx_rec);

%% 3. 3대 회복 지표 정량 계산
% (1) 가뭄 최저점(t0) 및 초기 증가량(Delta SM)
[sm_min, min_idx] = min(sm_sub(1:30)); % 전환 초기 30일 내 최저점
t0_date = d_sub(min_idx);

% 최저점 이후 첫 유의미한 강수 피크 직후(15일 이내) 최대 토양수분 탐색
search_win = min_idx : min(min_idx + 15, length(sm_sub));
[sm_peak, rel_peak_idx] = max(sm_sub(search_win));
peak_idx = search_win(rel_peak_idx);
peak_date = d_sub(peak_idx);

delta_SM_init = sm_peak - sm_min; % 초기 증가량 (m^3/m^3)

% (2) 회복 소요시간 (최저점 이후 이동평균 토양수분이 기준선에 처음 도달한 일수)
rec_hit_rel = find(sm_sm_sub(min_idx:end) >= sm_baseline, 1, 'first');
if ~isempty(rec_hit_rel)
    rec_idx = min_idx + rec_hit_rel - 1;
    rec_date = d_sub(rec_idx);
    T_rec_days = days(rec_date - t0_date);
else
    rec_idx = NaN; T_rec_days = NaN;
end

% (3) 회복 지속성 (피크 이후 14일간 기준선 이상 유지 일수 비율 및 감소율)
hold_win = peak_idx : min(peak_idx + 14, length(sm_sub));
sustain_days = sum(sm_sub(hold_win) >= sm_baseline);
sustain_ratio = (sustain_days / length(hold_win)) * 100;

%% 4. 그래프 시각화
fig = figure('Color', 'w', 'Position', [100, 100, 1150, 720]);
ax = gca;

% --- [왼쪽 축] 표층 토양수분 (따뜻한 짙은 오렌지/갈색 계열) ---
yyaxis left
h1 = plot(dates, sm_interp, '-', 'Color', [0.90 0.55 0.35 0.45], 'LineWidth', 0.8); hold on;
h2 = plot(dates, sm_smooth, '-', 'Color', [0.80 0.32 0.00], 'LineWidth', 1.8);
h3 = yline(sm_baseline, '--k', ...
    'LineWidth', 1.2, 'LabelHorizontalAlignment', 'left');
ylabel('표층 토양수분 (m^3/m^3)', 'FontSize', 14, 'FontWeight', 'bold');
ylim([0.1, 0.5]);
ax.YColor = [0.80 0.32 0.00]; % 왼쪽 Y축 색상을 토양수분 선 색과 통일

% --- [오른쪽 축] 일 강수량 (선명한 블루 계열) ---
yyaxis right
h4 = bar(dates, precip, 1.0, 'FaceColor', [0.12 0.47 0.71], 'FaceAlpha', 0.40, 'EdgeColor', 'none');
ylabel('일 강수량 (mm/day)', 'FontSize', 14, 'FontWeight', 'bold');
ylim([0, max(precip)*1.3]);
ax.YColor = [0.12 0.47 0.71]; % 오른쪽 Y축 색상을 강수량 막대 색과 통일

% 회복 분석 구간 음영 표시 (연한 회색 또는 연노랑)
h5 = xregion(d_sub(1), d_sub(end), 'FaceColor', [0.95 0.85 0.30], 'FaceAlpha', 0.18);

% 범례(Legend) 추가
legend([h1, h2, h3, h4, h5], ...
    {'일평균 토양수분(SMAP)', 'SMAP 7일 이동평균', 'SMAP 기준선 (0.262)', '일평균 강수량 (GPM)', '회복 분석 구간'}, ...
    'Location', 'northwest', 'FontSize', 10);

title('전체 기간 강수(GPM) 변화 (2021.01 ~ 2023.08)', 'FontSize', 13, 'FontWeight', 'bold');
grid on;
%%

% --- [하단 패널] 가뭄 종료 및 강수 회복 동역학 확대 ---

yyaxis right
bar(d_sub, p_sub, 0.7, 'FaceColor', [0.4 0.7 0.9], 'FaceAlpha', 0.35, 'EdgeColor', 'none');
ylabel('일 강수량 (mm/day)', 'FontSize', 14, 'FontWeight', 'bold');
ylim([0, max(p_sub)*1.35]);

yyaxis left
plot(d_sub, sm_sub, '-o', 'Color', [0.5 0.7 0.9], 'MarkerSize', 3, 'LineWidth', 1.0); hold on;
plot(d_sub, sm_sm_sub, '-', 'Color', [0.05 0.35 0.70], 'LineWidth', 2.2);
yline(sm_baseline, '--k', 'LineWidth', 1.2);

% 주요 지점 마커 표시
plot(t0_date, sm_min, 'rv', 'MarkerFaceColor', 'r', 'MarkerSize', 8);
plot(peak_date, sm_peak, 'b^', 'MarkerFaceColor', 'b', 'MarkerSize', 8);
if ~isnan(rec_idx)
    plot(rec_date, sm_sm_sub(rec_idx), 'gs', 'MarkerFaceColor', 'g', 'MarkerSize', 9);
end

% 피크 이후 14일 지속성 구간 음영
xregion(d_sub(hold_win(1)), d_sub(hold_win(end)), 'FaceColor', [0.2 0.75 0.4], 'FaceAlpha', 0.15);

% 지표 요약 텍스트 박스 삽입
summaryStr = {
    sprintf('1. 초기 증가량 (\\DeltaSM): +%.3f m^3/m^3', delta_SM_init), ...
    sprintf('2. 회복 소요시간 (T_{rec}): %d 일', T_rec_days), ...
    sprintf('3. 회복 지속성 (피크 후 14일 기준선 유지): %d/15일 (%.0f%%)', sustain_days, sustain_ratio)
};
text(d_sub(2), 0.46, summaryStr, 'BackgroundColor', 'w', 'EdgeColor', [0.3 0.3 0.3], ...
    'FontSize', 10, 'FontWeight', 'bold');

ylabel('표층 토양수분 (m^3/m^3)', 'FontSize', 14, 'FontWeight', 'bold');
ylim([0.1, 0.5]);
title('강수 회복기 표층 토양수분 반응 확대 (초기 증가량 · 소요시간 · 지속성)', 'FontSize', 12, 'FontWeight', 'bold');
grid on;
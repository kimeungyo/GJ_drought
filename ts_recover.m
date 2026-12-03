%% 1. 데이터 로드 및 전처리

clear; clc; close all;

T = readtable('Yeongsan_Rural_Daily_202101_202308.csv');
dates  = datetime(T.date);
precip = T.GPM_precip_mm;
sm     = T.SMAP_surface;

sm_interp = fillmissing(sm, 'linear');
sm_smooth = movmean(sm_interp, 5);

% 2023년 4월 1일 ~ 8월 31일 집중 구간
idx = (dates >= datetime(2023, 4, 1)) & (dates <= datetime(2023, 8, 31));
d_sub  = dates(idx);
p_sub  = precip(idx);
sm_sub = sm_interp(idx);
sm_sm  = sm_smooth(idx);

% 기준선 설정: 가뭄 말기(2023년 4월 평균) vs 정상 기준(2021년 5~7월 평균)
idx_2021   = (dates >= datetime(2021, 5, 1)) & (dates <= datetime(2021, 7, 31));
sm_drought = mean(sm_sub(d_sub <= datetime(2023, 4, 30)), 'omitnan');
sm_wet     = mean(sm_interp(idx_2021), 'omitnan');

%% 2. 초기 증가량 및 회복 소요시간 자동 계산
idx_search_min = find(d_sub >= datetime(2023, 4, 20) & d_sub <= datetime(2023, 5, 10));
[sm_min, rel_min] = min(sm_sm(idx_search_min));
min_idx = idx_search_min(rel_min);
t_min = d_sub(min_idx);

idx_search_peak = min_idx : min(min_idx + 15, length(sm_sm));
[sm_peak1, rel_pk] = max(sm_sm(idx_search_peak));
pk_idx = idx_search_peak(rel_pk);
t_pk1 = d_sub(pk_idx);
delta_sm = sm_peak1 - sm_min;

rec_rel = find(sm_sm(min_idx:end) >= sm_wet, 1, 'first');
rec_idx = min_idx + rec_rel - 1;
t_rec = d_sub(rec_idx);
days_to_rec = days(t_rec - t_min);

%% 3. 단독 그래프 시각화
fig = figure('Name', 'Soil Moisture Recovery Timing & Amplitude', ...
             'Color', 'w', 'Position', [100, 100, 1300, 580]);

fs_title = 16;
fs_label = 15;
fs_tick  = 14;
fs_box   = 13;

% [오른쪽 Y축] 일 강수량 (파란색 배경 막대)
yyaxis right
b1 = bar(d_sub, p_sub, 0.85, 'FaceColor', [0.20 0.52 0.82], 'FaceAlpha', 0.35, 'EdgeColor', 'none');
ylabel('일 강수량 (GPM, mm/day)', 'FontSize', fs_label, 'FontWeight', 'bold', 'Color', [0.10 0.40 0.75]);
ylim([0, max(p_sub) * 1.25]);
ax = gca;
ax.YColor = [0.10 0.40 0.75];

% [왼쪽 Y축] 표층 토양수분 (짙은 적갈색 선으로 대비 강화)
yyaxis left
hold on;
sm_color = [0.82 0.32 0.00];
p1 = plot(d_sub, sm_sm, '-', 'Color', sm_color, 'LineWidth', 3.0);

% 기준선 (오른쪽 정렬로 좌측 상단 범례와 겹침 방지)
yline(sm_drought, '--r', sprintf('가뭄 상태 (%.3f)', sm_drought), ...
      'LineWidth', 1.4, 'FontSize', fs_box, 'FontWeight', 'bold', 'LabelHorizontalAlignment', 'right');
yline(sm_wet, '--', sprintf('정상 기준선: 2021.05~07 (%.3f)', sm_wet), ...
      'LineWidth', 1.4, 'FontSize', fs_box, 'FontWeight', 'bold', 'Color', [0.05 0.50 0.15], 'LabelHorizontalAlignment', 'right');

% 주요 지점 마커
pt_min = plot(t_min, sm_min, 'rv', 'MarkerFaceColor', 'r', 'MarkerSize', 11);
pt_pk1 = plot(t_pk1, sm_peak1, '^', 'Color', [0.05 0.30 0.75], 'MarkerFaceColor', [0.05 0.30 0.75], 'MarkerSize', 11);
pt_rec = plot(t_rec, sm_sm(rec_idx), 'gs', 'MarkerFaceColor', [0.05 0.65 0.20], 'MarkerSize', 12);

% [수직선] 초기 증가량 표시
plot([t_pk1, t_pk1], [sm_min, sm_peak1], '-r', 'LineWidth', 2.4);
text(t_pk1 + days(1.5), (sm_min + sm_peak1)/2, sprintf('초기 증가량\n+%.3f m^3/m^3', delta_sm), ...
     'Color', 'r', 'FontSize', fs_box, 'FontWeight', 'bold', 'BackgroundColor', [1 1 1 0.80]);

% [수평선] 회복 소요시간 표시
plot([t_min, t_rec], [sm_wet, sm_wet], '-', 'Color', [0.05 0.50 0.15], 'LineWidth', 2.6);
text(t_min + (t_rec - t_min)/2, sm_wet + 0.025, sprintf('회복 소요시간: %d일', days_to_rec), ...
     'HorizontalAlignment', 'center', 'Color', [0.05 0.50 0.15], ...
     'FontSize', fs_box, 'FontWeight', 'bold', 'BackgroundColor', [1 1 1 0.80]);

ylabel('표층 토양수분 (m^3/m^3)', 'FontSize', fs_label, 'FontWeight', 'bold', 'Color', sm_color);
xlabel('날짜 (2023년 월-일)', 'FontSize', fs_label, 'FontWeight', 'bold');
ylim([0.12, 0.50]);
ax.YColor = sm_color;

set(gca, 'FontSize', fs_tick, 'LineWidth', 1.2);
xtickformat('MM-dd');
title('영산강 중류 농경지 강수 유입에 따른 표층 토양수분 초기 증가량 및 회복 소요시간 (2023.04 ~ 08)', ...
      'FontSize', fs_title, 'FontWeight', 'bold');
grid on; box on;

legend([p1, b1, pt_min, pt_pk1, pt_rec], ...
       {'표층 토양수분 (5일 평균)', '일 강수량 (우측축)', '가뭄 최저점', '초기 강수 피크', '정상 기준 도달점'}, ...
       'Location', 'northwest', 'FontSize', fs_box, 'Box', 'on', 'Color', 'w');
%% 4. 정량 지표 요약 출력
fprintf('=== [2023년 표층 토양수분 회복 정량 지표] ===\n');
fprintf('1. 가뭄 상태 기준 (4월 평균)   : %.3f m^3/m^3\n', sm_drought);
fprintf('2. 회복 안착 기준 (7~8월 평균) : %.3f m^3/m^3\n', sm_wet);
fprintf('3. 가뭄 최저점 (t_min)         : %s (%.3f m^3/m^3)\n', datestr(t_min, 'yyyy-mm-dd'), sm_min);
fprintf('4. 초기 강수 피크 (t_pk1)      : %s (%.3f m^3/m^3)\n', datestr(t_pk1, 'yyyy-mm-dd'), sm_peak1);
fprintf('5. 초기 증가량 (Delta SM)      : +%.3f m^3/m^3\n', delta_sm);
fprintf('6. 회복 기준 도달점 (t_rec)    : %s (소요시간: %d일)\n', datestr(t_rec, 'yyyy-mm-dd'), days_to_rec);
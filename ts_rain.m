%% 1. 데이터 로드 및 2023년 4월 20일 ~ 8월 31일 추출
clear; clc; close all;

T = readtable('Yeongsan_Rural_Daily_202101_202310.csv');
dates  = datetime(T.date);
precip = T.GPM_precip_mm;
sm     = fillmissing(T.SMAP_surface, 'linear'); % 피크 진폭 보존을 위해 원본 보간값 사용

idx = (dates >= datetime(2023, 4, 20)) & (dates <= datetime(2023, 8, 31));
d_sub  = dates(idx);
p_sub  = precip(idx);
sm_sub = sm(idx);

%% 2. 독립 강수 이벤트 자동 추출 및 반응 효율 계산
% 일 강수량 5mm 이상을 강수일로 정의, 2일 이상 무강우 시 별도 이벤트로 분리
rain_days = find(p_sub >= 5.0);
events = [];

if ~isempty(rain_days)
    ev_start = rain_days(1);
    ev_end   = rain_days(1);
    
    for k = 2:length(rain_days)
        if (rain_days(k) - ev_end) <= 2
            ev_end = rain_days(k); % 연속 강수 이벤트로 병합
        else
            events = [events; ev_start, ev_end];
            ev_start = rain_days(k);
            ev_end   = rain_days(k);
        end
    end
    events = [events; ev_start, ev_end];
end

% 주요 이벤트(누적 강수량 15mm 이상) 필터링 및 지표 산출
min_precip_thresh = 15.0;
ev_dates = datetime.empty;
P_tot    = [];
SM_pre   = [];
SM_peak  = [];
Delta_SM = [];
Eff_10mm = []; % 강수 10mm당 토양수분 증가량 (m^3/m^3 per 10mm)

for i = 1:size(events, 1)
    s_idx = events(i, 1);
    e_idx = events(i, 2);
    p_sum = sum(p_sub(s_idx:e_idx));
    
    if p_sum >= min_precip_thresh && s_idx > 1
        pre_val  = sm_sub(s_idx - 1);
        pk_end   = min(e_idx + 2, length(sm_sub)); % 강수 종료 후 2일까지 피크 탐색
        peak_val = max(sm_sub(s_idx:pk_end));
        d_sm     = max(0, peak_val - pre_val);
        
        ev_dates(end+1, 1) = d_sub(s_idx);
        P_tot(end+1, 1)    = p_sum;
        SM_pre(end+1, 1)   = pre_val;
        SM_peak(end+1, 1)  = peak_val;
        Delta_SM(end+1, 1) = d_sm;
        Eff_10mm(end+1, 1) = (d_sm / p_sum) * 10; % 10mm당 반응 효율
    end
end

% 콘솔에 이벤트별 정량표 출력
ResultTable = table(datestr(ev_dates, 'mm-dd'), round(P_tot, 1), round(SM_pre, 3), ...
                    round(Delta_SM, 3), round(Eff_10mm, 4), ...
                    'VariableNames', {'시작일', '누적강수_mm', '선행SM', 'SM증가량', '반응효율_10mm당'});
disp('=== [주요 강수 이벤트별 표층 토양수분 반응 효율 요약] ===');
disp(ResultTable);

%% 3. 2단 시각화 (좌: 이벤트별 반응 효율 & 누적강수 / 우: 선행 토양수분 vs 반응 효율)
fig = figure('Color', 'w', 'Position', [90, 90, 1340, 560]);
tiledlayout(1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

% 회복 기준일(6월 28일) 전후로 시기 구분 (가뭄 해갈기 vs 장마 습윤기)
is_early = ev_dates < datetime(2023, 6, 28);

% --- [왼쪽 패널] 강수 이벤트별 반응 효율 막대그래프 ---
ax1 = nexttile; hold on;
x_cat = 1:length(ev_dates);
b_early = bar(x_cat(is_early), Eff_10mm(is_early), 0.6, 'FaceColor', [0.85 0.35 0.15]);
b_late  = bar(x_cat(~is_early), Eff_10mm(~is_early), 0.6, 'FaceColor', [0.15 0.50 0.78]);

% 막대 위에 누적 강수량(mm) 표기
for i = 1:length(ev_dates)
    text(x_cat(i), Eff_10mm(i) + max(Eff_10mm)*0.03, sprintf('%.0fmm', P_tot(i)), ...
         'HorizontalAlignment', 'center', 'FontSize', 10.5, 'FontWeight', 'bold', 'Color', [0.2 0.2 0.2]);
end

xticks(x_cat);
xticklabels(datestr(ev_dates, 'mm-dd'));
xtickangle(30);
ylim([0, max(Eff_10mm) * 1.18]);
ylabel('강수 반응 효율 (\DeltaSM / 10 mm)', 'FontSize', 13, 'FontWeight', 'bold');
xlabel('강수 이벤트 시작일 (2023년 월-일)', 'FontSize', 13, 'FontWeight', 'bold');
title('주요 강수 이벤트별 표층 토양수분 충전 효율', 'FontSize', 14, 'FontWeight', 'bold');
legend([b_early, b_late], {'가뭄 해갈기 (6/28 이전)', '습윤 안착기 (6/28 이후)'}, ...
       'Location', 'northeast', 'FontSize', 11.5, 'Box', 'on');
grid on; box on; set(ax1, 'FontSize', 11.5);

% --- [오른쪽 패널] 선행 토양수분(SM_pre)에 따른 비선형 반응 효율 ---
ax2 = nexttile; hold on;
s1 = scatter(SM_pre(is_early), Eff_10mm(is_early), 95, [0.85 0.35 0.15], 'filled', 'MarkerEdgeColor', 'k');
s2 = scatter(SM_pre(~is_early), Eff_10mm(~is_early), 95, [0.15 0.50 0.78], 'filled', 'MarkerEdgeColor', 'k');

% 각 점 옆에 날짜 라벨 표시
for i = 1:length(ev_dates)
    text(SM_pre(i) + 0.004, Eff_10mm(i), datestr(ev_dates(i), 'mm-dd'), ...
         'FontSize', 10.5, 'FontWeight', 'bold', 'Color', [0.25 0.25 0.25]);
end

% 추세선 (2차 다항식 또는 선형 회귀선으로 비선형 관계 시각화)
if length(SM_pre) >= 4
    p_fit = polyfit(SM_pre, Eff_10mm, 2);
    x_fit = linspace(min(SM_pre)*0.95, max(SM_pre)*1.03, 100);
    y_fit = polyval(p_fit, x_fit);
    plot(x_fit, y_fit, '--k', 'LineWidth', 1.6);
end

xlabel('강수 직전 선행 토양수분 SM_{pre} (m^3/m^3)', 'FontSize', 13, 'FontWeight', 'bold');
ylabel('강수 반응 효율 (\DeltaSM / 10 mm)', 'FontSize', 13, 'FontWeight', 'bold');
title('선행 토양수분 상태에 따른 비선형 충전 효율 변화', 'FontSize', 14, 'FontWeight', 'bold');
legend([s1, s2], {'가뭄 해갈기 (건조 선행조건)', '습윤 안착기 (습윤 선행조건)'}, ...
       'Location', 'northeast', 'FontSize', 11.5, 'Box', 'on');
grid on; box on; set(ax2, 'FontSize', 11.5);
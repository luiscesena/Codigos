function plot_EPR_total(EPR_total_cond, time_w, subVars)
figure('Color', 'w'); hold on;
for j_cond = 1:numel(subVars)
    plot(time_w, EPR_total_cond{j_cond}, 'LineWidth', 2, ...
        'DisplayName', subVars{j_cond});
end
xlabel('Time (frames)'); ylabel('Total EPR');
title('Temporal entropy production rate');
legend('Location', 'best'); grid on; hold off;
end
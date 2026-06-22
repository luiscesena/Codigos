function plot_EPR_bar(EPR_cond, subVars)
figure;
bar(EPR_cond);
set(gca, 'XTickLabel', subVars);
ylabel('EPR Total (A.U.)');
title('Costo Termodinámico por Condición');
grid on;
end
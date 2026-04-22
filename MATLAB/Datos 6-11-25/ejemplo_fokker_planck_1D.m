function ejemplo_fokker_planck_1D()
% EJEMPLO_FOKKER_PLANCK_1D
% Demo simple de flujo estacionario en 1D:
%   dP/dt = -dJ/dx
%   J = F*P - D*dP/dx
%
% Con:
%   U(x) = potencial efectivo
%   Pss(x) ~ exp(-U)
%   F(x) = -D*dU/dx + J0./Pss
%
% Si J0 = 0 -> equilibrio detallado
% Si J0 ~= 0 -> flujo estacionario no nulo (fuera de equilibrio)

clc; close all;

%% Parámetros
Nx = 500;
x  = linspace(-4,4,Nx)';
dx = x(2)-x(1);

D  = 1.0;      % difusión efectiva
kT = 1.0;      % escala térmica (si U ya está en unidades kT, deja kT=1)
J0 = 0.02;     % flujo estacionario impuesto (0 = equilibrio)

% Potencial de doble pozo
a = 2.0;
b = 0.2;       % asimetría
U_phys = a*(x.^4 - 2*x.^2) + b*x;   % potencial "físico"

% Si quieres U/kT:
U = (U_phys - min(U_phys)) / kT;

%% Distribución estacionaria
Pss = exp(-U);
Pss = Pss / trapz(x,Pss);   % normalización

%% Derivadas
dUdx = gradient(U, dx);
dPdx = gradient(Pss, dx);

%% Fuerza efectiva
% F = -D*dU/dx + Jss/Pss
eps0 = 1e-12;
F = -D .* dUdx + J0 ./ max(Pss, eps0);

%% Flujo estacionario
Jss = F .* Pss - D .* dPdx;

%% Verificación de estacionariedad: dJ/dx ~ 0
dJdx = gradient(Jss, dx);

%% Barrera DeltaU
deltaU = max(U) - min(U);

%% EPR simple
% En 1D, una forma útil:
%   EPR ~ ∫ J^2 / (D P) dx
EPR = trapz(x, (Jss.^2) ./ max(D*Pss, eps0));

%% Mostrar resultados
fprintf('--- RESULTADOS ---\n');
fprintf('D      = %.4f\n', D);
fprintf('kT     = %.4f\n', kT);
fprintf('J0     = %.4f\n', J0);
fprintf('DeltaU = %.4f (en unidades de kT si U=-ln Pss)\n', deltaU);
fprintf('max|J| = %.4e\n', max(abs(Jss)));
fprintf('max|dJ/dx| = %.4e\n', max(abs(dJdx)));
fprintf('EPR    = %.4e\n', EPR);

%% Figuras
figure('Color','w','Name','Fokker-Planck 1D');

subplot(2,2,1)
plot(x, U, 'm-', 'LineWidth', 2);
grid on
xlabel('x')
ylabel('U(x)/kT')
title('Paisaje efectivo')

subplot(2,2,2)
plot(x, Pss, 'b-', 'LineWidth', 2);
grid on
xlabel('x')
ylabel('P_{ss}(x)')
title('Distribución estacionaria')

subplot(2,2,3)
plot(x, F, 'Color', [0.85 0.5 0], 'LineWidth', 2);
grid on
xlabel('x')
ylabel('F(x)')
title('Fuerza efectiva')

subplot(2,2,4)
plot(x, Jss, 'r-', 'LineWidth', 2); hold on
yline(0,'k--');
grid on
xlabel('x')
ylabel('J_{ss}(x)')
title(sprintf('Flujo estacionario (EPR = %.3e)', EPR))

sgtitle('Ejemplo continuo tipo Fokker-Planck')
end
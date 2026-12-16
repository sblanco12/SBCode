%% tensile_analysis_M008_G27.m
%  Mechanics of Solids - Tensile Test Lab - Section M008, Group 27
%  MATLAB R2025a.  Single script, copy-and-paste ready.
%
%  Produces:
%    Output 1  Figures 1-5 + tables : each material (steel, aluminum, CF45,
%                                     CF90, one Group 27 plastic run)
%    Output 2  Figure 6 + tables    : steel, MTS crosshead vs extensometer
%    Output 3  Figure 7 + tables    : both metals, engineering + true curves
%    Output 4  Figure 8 + tables    : carbon fiber 45 vs 90
%    Output 5  Figure 9             : all materials together
%    Output 6  tables               : Group 27 plastics (orange/white/yellow)
%
%  Data: MTS793 "specimen.dat" exports (tab separated, 5 header lines,
%  columns Axial Force [lbf], Axial Displacement [in], Axial Strain [in/in]).
%  Each data set may be either a plain file  (e.g. Steel.dat)  or a folder
%  with that name holding specimen.dat  (e.g. Steel.dat/specimen.dat).
%
%  Internal units: force lbf, length in, stress MPa, modulus MPa (shown in
%  GPa), energy density MPa = MJ/m^3.  Display can be switched to US units.

clear; clc; close all;

%% =====================================================================
%  1. USER SETTINGS  (everything you may want to edit is in this section)
%  =====================================================================

% ---- 1a. Specimen measurements (inches) -------------------------------
%  Li, wi, ti = initial gauge length, width, thickness
%  Lf, wf, tf = final  gauge length, width, thickness (after fracture)
%  Li is also the gauge length used for the MTS (crosshead) strain.
%   Key               Data file              Label               Li      wi      ti      Lf      wf      tf
specData = {
    'Steel'           'Steel.dat'            'Steel'             2.817   0.5060  0.0615  3.3875  0.4540  0.0600
    'Aluminum'        'Aluminum.dat'         'Aluminum'          2.54    0.530   0.060   2.83    0.514   0.057
    'CF45'            'CF45.dat'             'Carbon Fiber 45'   6.5     0.5     0.062   7.25    0.3925  0.0210
    'CF90'            'CF90.dat'             'Carbon Fiber 90'   6.469   0.5195  0.0620  6.5     0.525   0.063
    'Plastic_Orange'  'Plastic_Orange.dat'   'Plastic (Orange)'  6.5     0.5     0.1     6.45    0.497   0.134
    'Plastic_White'   'Plastic_White.dat'    'Plastic (White)'   6.4     0.5     0.1     6.8     0.486   0.137
    'Plastic_Yellow'  'Plastic_Yellow.dat'   'Plastic (Yellow)'  6.4     0.5     0.1     6.5625  0.5055  0.1365
    };

% ---- 1b. Plot colour of every material (same colour in every figure) --
matColors = {
    'Steel'           [0.00 0.45 0.74]     % blue
    'Aluminum'        [0.47 0.67 0.19]     % green
    'CF45'            [0.15 0.15 0.15]     % black
    'CF90'            [0.64 0.08 0.18]     % dark red
    'Plastic_Orange'  [0.93 0.47 0.10]     % orange
    'Plastic_White'   [0.55 0.55 0.60]     % grey (white would be invisible)
    'Plastic_Yellow'  [0.85 0.70 0.00]     % yellow/gold
    };

% ---- 1c. Which Group 27 plastic run is used in Outputs 1 and 5 ---------
plasticChoice = 'Orange';          % 'Orange', 'White' or 'Yellow'

% ---- 1d. Units shown in plots/tables ----------------------------------
useUSUnits = false;                % false = MPa, GPa, MJ/m^3
                                   % true  = ksi, Msi, in-lbf/in^3

% ---- 1e. Measurement uncertainties ------------------------------------
unc.caliper   = 0.0005;            % in,  widths and thicknesses (+/-)
unc.length    = 1/32;              % in,  gauge lengths Li, Lf (+/-)
unc.loadRel   = 0.005;             % load cell: +/-0.5 % of reading ...
unc.loadFloor = 1.0;               % ... but never less than +/-1 lbf
unc.crosshead = 0.001;             % in,  MTS crosshead displacement (+/-)
unc.extRel    = 0.005;             % extensometer: +/-0.5 % of reading ...
unc.extFloor  = 1e-5;              % ... but never less than +/-1e-5 in/in

% ---- 1f. Analysis options ---------------------------------------------
opt.offset       = 0.002;          % 0.2 % offset for yield
opt.dropFrac     = 0.15;           % rupture = last point before a one-sample
                                   % load drop larger than 15 % of max load
opt.E_spanFrac   = 0.20;           % automatic modulus search: each trial window
                                   % covers this fraction of the max stress
opt.E_minPts     = 5;              % ... and at least this many points
opt.E_minR2      = 0.995;          % ... and must be this straight (R^2)
opt.E_maxStart   = 0.80;           % ... and must start below 80 % of max stress
opt.extSatStrain = 0.037;          % extensometer saturation strain (in/in)
opt.extJumpTol   = 0.002;          % a one-sample extensometer jump larger than
                                   % this is also treated as saturation
opt.trueToRupture = false;         % false: true curve drawn to the ultimate point
                                   % (formula valid until necking); true: to rupture
nErrorBars = 25;                   % error bars drawn at this many points per curve

% ---- 1g. Optional manual modulus windows ------------------------------
%  [lowStress highStress] in the DISPLAY stress unit (MPa or ksi).
%  [NaN NaN] = automatic (steepest straight part of the curve).
E_window = {
    'Steel'           [NaN NaN]        % steel, MTS crosshead strain
    'Steel_Ext'       [NaN NaN]        % steel, extensometer strain
    'Aluminum'        [NaN NaN]
    'CF45'            [NaN NaN]
    'CF90'            [NaN NaN]
    'Plastic_Orange'  [NaN NaN]
    'Plastic_White'   [NaN NaN]
    'Plastic_Yellow'  [NaN NaN]
    };

% ---- 1h. Published values for Output 3 (ALWAYS in MPa and GPa) --------
%   Key         Ultimate  Rupture  Yield   E      Source
%               (MPa)     (MPa)    (MPa)   (GPa)
pubData = {
    'Steel'     440       NaN      370     205    'AISI 1018 cold drawn'
    'Aluminum'  310       NaN      276     68.9   '6061-T6'
    };

% ---- 1i. Saving (optional) --------------------------------------------
exportTablesToExcel = false;       % true = write every table to an .xlsx file
excelFileName       = 'Tensile_Results_M008_G27.xlsx';
saveFigures         = false;       % true = save every figure as .png
figureDPI           = 300;

%% =====================================================================
%  2. CONSTANTS AND UNIT HANDLING
%  =====================================================================
PSI2MPA = 0.00689475729;           % 1 psi = 0.006894757 MPa

if useUSUnits
    U.s  = 'ksi';          U.sF = 1/6.89475729;     % MPa    -> ksi
    U.E  = 'Msi';          U.EF = 1/6.89475729;     % GPa    -> Msi
    U.W  = 'in-lbf/in^3';  U.WF = 145.0377377;      % MJ/m^3 -> in-lbf/in^3 (psi)
else
    U.s  = 'MPa';          U.sF = 1;
    U.E  = 'GPa';          U.EF = 1;
    U.W  = 'MJ/m^3';       U.WF = 1;
end

%% =====================================================================
%  3. LOCATE THE DATA FOLDER
%  =====================================================================
%  Looks for Steel.dat next to this script, in a "tensile_data" subfolder,
%  or in the current folder.  If it is not found a folder picker opens.
scriptDir = fileparts(mfilename('fullpath'));
if isempty(scriptDir), scriptDir = pwd; end
candidates = {scriptDir, fullfile(scriptDir,'tensile_data'), ...
              pwd,       fullfile(pwd,'tensile_data')};
dataDir = '';
for c = 1:numel(candidates)
    if exist(fullfile(candidates{c}, 'Steel.dat'), 'file') || ...
       isfolder(fullfile(candidates{c}, 'Steel.dat'))
        dataDir = candidates{c};
        break
    end
end
if isempty(dataDir)
    dataDir = uigetdir(pwd, 'Select the folder that contains Steel.dat');
    if isequal(dataDir, 0)
        error('No data folder selected - script stopped.');
    end
end
fprintf('Data folder: %s\n\n', dataDir);

%% =====================================================================
%  4. READ AND ANALYSE EVERY SPECIMEN (MTS crosshead strain)
%  =====================================================================
nSpec = size(specData, 1);
S = struct([]);                    % one element per specimen

for k = 1:nSpec
    s.key   = specData{k,1};
    s.file  = specData{k,2};
    s.label = specData{k,3};
    s.color = lookupValue(matColors, s.key, [0 0 0]);

    % ---- geometry and its uncertainty ----
    s.Li = specData{k,4};  s.wi = specData{k,5};  s.ti = specData{k,6};
    s.Lf = specData{k,7};  s.wf = specData{k,8};  s.tf = specData{k,9};
    s.dL = unc.length;     s.dC = unc.caliper;

    s.A0  = s.wi * s.ti;                                     % initial area, in^2
    s.dA0 = s.A0 * sqrt((s.dC/s.wi)^2 + (s.dC/s.ti)^2);      % product rule
    s.Af  = s.wf * s.tf;                                     % final area, in^2
    s.dAf = s.Af * sqrt((s.dC/s.wf)^2 + (s.dC/s.tf)^2);

    % percent elongation = (Lf - Li)/Li * 100
    s.elong  = (s.Lf - s.Li) / s.Li * 100;
    s.dElong = 100 * sqrt((s.dL/s.Li)^2 + (s.Lf*s.dL/s.Li^2)^2);

    % ---- raw data ----
    D = readMTS(fullfile(dataDir, s.file));
    s.raw = D;

    % ---- rupture point (from the load signal) ----
    iR = findRupture(D.force, opt.dropFrac);
    s.iRupture = iR;

    % ---- MTS engineering strain = displacement / Li ----
    F   = D.force(1:iR);
    eps = D.disp(1:iR) / s.Li;
    % strain uncertainty: crosshead (absolute) and Li (relative), combined
    dEps = sqrt((unc.crosshead/s.Li)^2 + (eps*s.dL/s.Li).^2);

    win = lookupValue(E_window, s.key, [NaN NaN]) / U.sF;     % -> MPa
    s.mts = analyzeCurve(F, eps, dEps, s.dL/s.Li, unc.crosshead/s.Li, ...
                         s, unc, opt, win, PSI2MPA);

    % ---- true rupture from the measured final area ----
    Fr = s.mts.Fend;                                      % load at rupture, lbf
    dFr = max(unc.loadRel*abs(Fr), unc.loadFloor);
    s.trueRupS  = Fr / s.Af * PSI2MPA;                    % MPa
    s.dTrueRupS = s.trueRupS * sqrt((dFr/Fr)^2 + (s.dAf/s.Af)^2);
    s.trueRupE  = log(s.A0 / s.Af);                       % ln(A0/Af)
    s.dTrueRupE = sqrt((s.dA0/s.A0)^2 + (s.dAf/s.Af)^2);

    if isempty(S), S = s; else, S(k) = s; end
    clear s
end

% handy index for each material
idx = @(key) find(strcmp({S.key}, key), 1);
iSt = idx('Steel');  iAl = idx('Aluminum');
iC45 = idx('CF45');  iC90 = idx('CF90');
iPl = idx(['Plastic_' plasticChoice]);
if isempty(iPl)
    error('plasticChoice must be Orange, White or Yellow.');
end
iPlAll = [idx('Plastic_Orange') idx('Plastic_White') idx('Plastic_Yellow')];

%% ---- Steel with the extensometer signal --------------------------------
st = S(iSt);
eExt = st.raw.strain(1:st.iRupture);
% use the extensometer only until it saturates (or jumps to its limit)
iSat = find(eExt >= 0.98*opt.extSatStrain, 1);
iJump = find(abs(diff(eExt)) > opt.extJumpTol, 1);
iExtEnd = min([iSat-1, iJump, numel(eExt)]);
FExt = st.raw.force(1:iExtEnd);
eExt = eExt(1:iExtEnd);
dEExt = max(unc.extRel*abs(eExt), unc.extFloor);
winExt = lookupValue(E_window, 'Steel_Ext', [NaN NaN]) / U.sF;
ext = analyzeCurve(FExt, eExt, dEExt, unc.extRel, unc.extFloor, ...
                   st, unc, opt, winExt, PSI2MPA);
fprintf(['Steel extensometer used up to point %d (strain %.5f) of %d; ' ...
         'the rest is ignored (saturated).\n\n'], iExtEnd, eExt(end), st.iRupture);

%% =====================================================================
%  5. OUTPUTS
%  =====================================================================
tblList = {};                      % every table, for the workspace / Excel
tblName = {};
figNo = 0;

%% ---------------- OUTPUT 1 : each material -----------------------------
out1 = [iSt iAl iC45 iC90 iPl];
for n = 1:numel(out1)
    m = S(out1(n));  R = m.mts;
    figNo = figNo + 1;
    newFigure(figNo, sprintf('Figure %d: %s - Engineering Stress-Strain Curve', figNo, m.label));
    hold on; grid on; box on;
    h = plotCurve(R.eps, R.sig*U.sF, R.dEps, R.dSig*U.sF, m.color, '-', ...
                  m.label, nErrorBars);
    h = [h, plotOffsetLine(R, U.sF, opt.offset, 'k', '--', '0.2% offset line')]; %#ok<AGROW>
    h = [h, plotPoints(R, U.sF, m.color)];                                    %#ok<AGROW>
    xlabel('Engineering strain (in/in)');
    ylabel(sprintf('Engineering stress (%s)', U.s));
    legend(h, 'Location', 'southeast');
    axis tight; yl = ylim; ylim([0 1.08*yl(2)]); xl = xlim; xlim([0 xl(2)*1.03]);
    hold off;

    % ---- Table n.1 : lab measurements ----
    rows = {'Initial gauge length Li (in)'; 'Initial width wi (in)'; ...
            'Initial thickness ti (in)';    'Final gauge length Lf (in)'; ...
            'Final width wf (in)';          'Final thickness tf (in)'; ...
            'Initial area A0 (in^2)';       'Final area Af (in^2)'; ...
            'Percent elongation (Lf-Li)/Li (%)'};
    vals = [m.Li m.dL; m.wi m.dC; m.ti m.dC; m.Lf m.dL; m.wf m.dC; m.tf m.dC; ...
            m.A0 m.dA0; m.Af m.dAf; m.elong m.dElong];
    data = pairCells(vals(:,1), vals(:,2));
    [T, nm] = printTable(sprintf('Table 1.%d (Output 1): %s - lab measurements', 2*n-1, m.label), ...
                         rows, {'Value', '+/-'}, data);
    tblList{end+1} = T; tblName{end+1} = nm; %#ok<SAGROW>

    % ---- Table n.2 : results ----
    rows = {sprintf('Ultimate stress (%s)', U.s); 'Ultimate strain (in/in)'; ...
            sprintf('Rupture stress (%s)', U.s);  'Rupture strain (in/in)'; ...
            sprintf('Yield stress, 0.2%% offset (%s)', U.s); 'Yield strain (in/in)'; ...
            sprintf('Modulus of toughness (%s)', U.W); ...
            sprintf('Modulus of resilience (%s)', U.W)};
    v = [R.su*U.sF  R.dsu*U.sF;  R.eu R.deu; ...
         R.sr*U.sF  R.dsr*U.sF;  R.er R.der; ...
         R.sy*U.sF  R.dsy*U.sF;  R.ey R.dey; ...
         R.UT*U.WF  R.dUT*U.WF;  R.Ur*U.WF  R.dUr*U.WF];
    [T, nm] = printTable(sprintf('Table 1.%d (Output 1): %s - results (MTS crosshead strain)', 2*n, m.label), ...
                         rows, {'Value', '+/-'}, pairCells(v(:,1), v(:,2)));
    tblList{end+1} = T; tblName{end+1} = nm; %#ok<SAGROW>
    if ~R.hasYield
        fprintf('   N/A: the 0.2%% offset line does not cross the curve for %s.\n\n', m.label);
    end
end

%% ---------------- OUTPUT 2 : steel, MTS vs extensometer ----------------
st = S(iSt); M = st.mts;
cMTS = st.color; cExt = 0.55*st.color;        % same hue, darker for the extensometer
figNo = figNo + 1;
newFigure(figNo, sprintf('Figure %d: Steel - MTS Crosshead vs Extensometer Strain', figNo));
hold on; grid on; box on;
h1 = plotCurve(M.eps,   M.sig*U.sF,   M.dEps,   M.dSig*U.sF,   cMTS, '-',  'Steel (MTS crosshead)', nErrorBars);
h2 = plotCurve(ext.eps, ext.sig*U.sF, ext.dEps, ext.dSig*U.sF, cExt, '-.', 'Steel (extensometer)', nErrorBars);
h3 = plotOffsetLine(M,   U.sF, opt.offset, cMTS, '--', '0.2% offset (MTS)');
h4 = plotOffsetLine(ext, U.sF, opt.offset, cExt, ':',  '0.2% offset (extensometer)');
h = [h1 h2 h3 h4];
if M.hasYield
    h(end+1) = plot(M.ey, M.sy*U.sF, 'o', 'MarkerSize', 9, 'LineWidth', 1.5, ...
        'MarkerEdgeColor', 'k', 'MarkerFaceColor', cMTS, ...
        'DisplayName', sprintf('Yield (MTS): %.4g %s, %.4g', M.sy*U.sF, U.s, M.ey));
end
if ext.hasYield
    h(end+1) = plot(ext.ey, ext.sy*U.sF, 's', 'MarkerSize', 9, 'LineWidth', 1.5, ...
        'MarkerEdgeColor', 'k', 'MarkerFaceColor', cExt, ...
        'DisplayName', sprintf('Yield (extensometer): %.4g %s, %.4g', ext.sy*U.sF, U.s, ext.ey));
end
xlabel('Engineering strain (in/in)');
ylabel(sprintf('Engineering stress (%s)', U.s));
legend(h, 'Location', 'southeast');
xEnd = max([ext.eps(end), M.ey]) * 1.6;           % zoom on the region both cover
if ~isfinite(xEnd) || xEnd <= 0, xEnd = ext.eps(end)*1.6; end
xlim([0 xEnd]); yl = ylim; ylim([0 yl(2)]);
hold off;

rows = {sprintf('Young''s modulus E (%s)', U.E); ...
        sprintf('Yield stress, 0.2%% offset (%s)', U.s); 'Yield strain (in/in)'; ...
        sprintf('Modulus of resilience (%s)', U.W)};
vM = [M.E/1000*U.EF  M.dE/1000*U.EF;  M.sy*U.sF M.dsy*U.sF;  M.ey M.dey;  M.Ur*U.WF M.dUr*U.WF];
vX = [ext.E/1000*U.EF ext.dE/1000*U.EF; ext.sy*U.sF ext.dsy*U.sF; ext.ey ext.dey; ext.Ur*U.WF ext.dUr*U.WF];
[T, nm] = printTable('Table 2.1 (Output 2): Steel - MTS crosshead vs extensometer', rows, ...
    {'MTS', 'MTS +/-', 'Extensometer', 'Ext +/-'}, ...
    [pairCells(vM(:,1), vM(:,2)), pairCells(vX(:,1), vX(:,2))]);
tblList{end+1} = T; tblName{end+1} = nm;

% percent difference, extensometer taken as the more accurate (reference) value
pd = @(x, ref) round((x - ref) ./ ref * 100, 2);
rows = {'(1) Yield stress'; '(1) Yield strain'; '(2) Young''s modulus E'};
data = num2cell([pd(M.sy, ext.sy); pd(M.ey, ext.ey); pd(M.E, ext.E)]);
[T, nm] = printTable('Table 2.2 (Output 2): Percent difference, (MTS - Ext)/Ext x 100 (%)', ...
    rows, {'Percent difference (%)'}, data);
tblList{end+1} = T; tblName{end+1} = nm;

%% ---------------- OUTPUT 3 : both metals --------------------------------
figNo = figNo + 1;
newFigure(figNo, sprintf('Figure %d: Steel and Aluminum - Engineering and True Stress-Strain Curves', figNo));
hold on; grid on; box on;
h = gobjects(0);
for i = [iSt iAl]
    m = S(i); R = m.mts;
    h = [h, plotCurve(R.eps, R.sig*U.sF, R.dEps, R.dSig*U.sF, m.color, '-', ...
                      [m.label ' engineering'], nErrorBars)]; %#ok<AGROW>
    if opt.trueToRupture, nT = numel(R.eps); else, nT = R.iU; end
    epsT = log(1 + R.eps(1:nT));                 % true strain
    sigT = R.sig(1:nT) .* (1 + R.eps(1:nT));     % true stress
    h(end+1) = plot(epsT, sigT*U.sF, '--', 'Color', m.color, 'LineWidth', 2, ...
                    'DisplayName', [m.label ' true']); %#ok<AGROW>
    h(end+1) = plot(m.trueRupE, m.trueRupS*U.sF, 'p', 'MarkerSize', 12, ...
        'MarkerEdgeColor', 'k', 'MarkerFaceColor', m.color, ...
        'DisplayName', [m.label ' true rupture (from A_f)']); %#ok<AGROW>
end
xlabel('Strain (in/in)');
ylabel(sprintf('Stress (%s)', U.s));
legend(h, 'Location', 'best');
xl = xlim; xlim([0 xl(2)]); yl = ylim; ylim([0 yl(2)]);
hold off;

rows = {sprintf('Ultimate stress (%s)', U.s); 'Ultimate strain (in/in)'; ...
        sprintf('Rupture stress (%s)', U.s);  'Rupture strain (in/in)'; ...
        sprintf('True rupture stress F_r/A_f (%s)', U.s); 'True rupture strain ln(A0/Af)'; ...
        sprintf('Yield stress, 0.2%% offset (%s)', U.s); 'Yield strain (in/in)'; ...
        sprintf('Young''s modulus E (%s)', U.E); ...
        sprintf('Modulus of toughness (%s)', U.W); ...
        sprintf('Modulus of resilience (%s)', U.W)};
data = {};
for i = [iSt iAl]
    m = S(i); R = m.mts;
    v = [R.su*U.sF R.dsu*U.sF; R.eu R.deu; R.sr*U.sF R.dsr*U.sF; R.er R.der; ...
         m.trueRupS*U.sF m.dTrueRupS*U.sF; m.trueRupE m.dTrueRupE; ...
         R.sy*U.sF R.dsy*U.sF; R.ey R.dey; R.E/1000*U.EF R.dE/1000*U.EF; ...
         R.UT*U.WF R.dUT*U.WF; R.Ur*U.WF R.dUr*U.WF];
    data = [data, pairCells(v(:,1), v(:,2))]; %#ok<AGROW>
end
[T, nm] = printTable('Table 3.1 (Output 3): Steel (MTS crosshead) and Aluminum - results', rows, ...
    {'Steel', 'Steel +/-', 'Aluminum', 'Aluminum +/-'}, data);
tblList{end+1} = T; tblName{end+1} = nm;

% comparison with published values (published values are in MPa / GPa)
rows = {sprintf('(1) Ultimate stress (%s)', U.s); sprintf('(2) Rupture stress (%s)', U.s); ...
        sprintf('(3) Yield stress (%s)', U.s);    sprintf('(4) Young''s modulus (%s)', U.E)};
data = {}; cols = {};
for i = [iSt iAl]
    m = S(i); R = m.mts;
    p = pubData(strcmp(pubData(:,1), m.key), :);
    expV = [R.su*U.sF; R.sr*U.sF; R.sy*U.sF; R.E/1000*U.EF];
    pubV = [p{2}*U.sF; p{3}*U.sF; p{4}*U.sF; p{5}*U.EF];
    data = [data, num2cell(roundSig(expV, 4)), num2cell(roundSig(pubV, 4)), ...
            num2cell(round((expV - pubV)./pubV*100, 2))]; %#ok<AGROW>
    cols = [cols, {[m.label ' measured'], [m.label ' published'], [m.label ' % diff']}]; %#ok<AGROW>
end
[T, nm] = printTable('Table 3.2 (Output 3): Percent difference from published values, (measured - published)/published x 100', ...
    rows, cols, data);
tblList{end+1} = T; tblName{end+1} = nm;
fprintf('   Published sources: Steel = %s, Aluminum = %s\n\n', ...
    pubData{strcmp(pubData(:,1),'Steel'),6}, pubData{strcmp(pubData(:,1),'Aluminum'),6});

%% ---------------- OUTPUT 4 : carbon fiber 45 and 90 ---------------------
figNo = figNo + 1;
newFigure(figNo, sprintf('Figure %d: Carbon Fiber 45 and 90 - Engineering Stress-Strain Curves', figNo));
hold on; grid on; box on;
h = gobjects(0);
for i = [iC45 iC90]
    m = S(i); R = m.mts;
    h = [h, plotCurve(R.eps, R.sig*U.sF, R.dEps, R.dSig*U.sF, m.color, '-', m.label, nErrorBars)]; %#ok<AGROW>
end
xlabel('Engineering strain (in/in)');
ylabel(sprintf('Engineering stress (%s)', U.s));
legend(h, 'Location', 'best');
xl = xlim; xlim([0 xl(2)]); yl = ylim; ylim([0 yl(2)]);
hold off;

rows = {sprintf('Ultimate stress (%s)', U.s); 'Ultimate strain (in/in)'; ...
        sprintf('Rupture stress (%s)', U.s);  'Rupture strain (in/in)'; ...
        sprintf('Modulus of toughness (%s)', U.W)};
data = {};
for i = [iC45 iC90]
    R = S(i).mts;
    v = [R.su*U.sF R.dsu*U.sF; R.eu R.deu; R.sr*U.sF R.dsr*U.sF; R.er R.der; R.UT*U.WF R.dUT*U.WF];
    data = [data, pairCells(v(:,1), v(:,2))]; %#ok<AGROW>
end
[T, nm] = printTable('Table 4.1 (Output 4): Carbon fiber 45 and 90 - results', rows, ...
    {'CF45', 'CF45 +/-', 'CF90', 'CF90 +/-'}, data);
tblList{end+1} = T; tblName{end+1} = nm;

%% ---------------- OUTPUT 5 : all materials -----------------------------
figNo = figNo + 1;
newFigure(figNo, sprintf('Figure %d: All Materials - Engineering Stress-Strain Curves', figNo));
hold on; grid on; box on;
h = gobjects(0);
for i = [iSt iAl iC45 iC90 iPl]
    m = S(i); R = m.mts;
    h = [h, plotCurve(R.eps, R.sig*U.sF, R.dEps, R.dSig*U.sF, m.color, '-', m.label, nErrorBars)]; %#ok<AGROW>
end
xlabel('Engineering strain (in/in)');
ylabel(sprintf('Engineering stress (%s)', U.s));
legend(h, 'Location', 'best');
xl = xlim; xlim([0 xl(2)]); yl = ylim; ylim([0 yl(2)]);
hold off;

%% ---------------- OUTPUT 6 : Group 27 plastics --------------------------
su  = arrayfun(@(i) S(i).mts.su,  iPlAll);       % ultimate stress, MPa
dsu = arrayfun(@(i) S(i).mts.dsu, iPlAll);
lab = {S(iPlAll).label};

rows = lab(:);
data = [pairCells(su(:)*U.sF, dsu(:)*U.sF), ...
        pairCells(arrayfun(@(i) S(i).mts.eu, iPlAll)', arrayfun(@(i) S(i).mts.deu, iPlAll)')];
[T, nm] = printTable('Table 6.1 (Output 6): Group 27 plastics - ultimate stress of each sample', ...
    rows, {sprintf('Ultimate stress (%s)', U.s), '+/-', 'Ultimate strain (in/in)', 'Strain +/-'}, data);
tblList{end+1} = T; tblName{end+1} = nm;

avgSu  = mean(su);
sdSu   = std(su);                                 % sample standard deviation
dAvgSu = sqrt(sum(dsu.^2)) / numel(su);           % propagated measurement uncertainty of the mean
[minSu, iMin] = min(su);  [maxSu, iMax] = max(su);
rows = {'Average ultimate stress'; 'Minimum ultimate stress recorded'; 'Maximum ultimate stress recorded'};
c1 = pairCells([avgSu; minSu; maxSu]*U.sF, [dAvgSu; dsu(iMin); dsu(iMax)]*U.sF);
data = [c1, {roundSig(sdSu*U.sF, 2); ''; ''}, {'all three'; lab{iMin}; lab{iMax}}];
[T, nm] = printTable(sprintf('Table 6.2 (Output 6): Group 27 plastics - ultimate stress summary (%s)', U.s), ...
    rows, {'Value', '+/- (measurement)', 'Std. deviation', 'Sample'}, data);
tblList{end+1} = T; tblName{end+1} = nm;

%% ---------------- modulus fit windows used (for checking) ---------------
rows = [{S.label}'; {'Steel (extensometer)'}];
allR = [arrayfun(@(x) x.mts, S, 'UniformOutput', false), {ext}];
data = cell(numel(allR), 4);
for i = 1:numel(allR)
    R = allR{i};
    data(i,:) = {roundSig(R.fitLo*U.sF, 4), roundSig(R.fitHi*U.sF, 4), ...
                 round(R.R2, 5), R.fitMode};
end
[T, nm] = printTable('Table A.1 (check): stress window used for each modulus fit', rows, ...
    {sprintf('Low (%s)', U.s), sprintf('High (%s)', U.s), 'R^2', 'Mode'}, data);
tblList{end+1} = T; tblName{end+1} = nm;

%% =====================================================================
%  6. OPTIONAL SAVING
%  =====================================================================
if exportTablesToExcel
    xlsPath = fullfile(scriptDir, excelFileName);
    if isfile(xlsPath), delete(xlsPath); end
    for t = 1:numel(tblList)
        writetable(tblList{t}, xlsPath, 'Sheet', tblName{t}, 'WriteRowNames', true);
    end
    fprintf('Tables written to %s\n', xlsPath);
end
if saveFigures
    for f = 1:figNo
        exportgraphics(figure(f), fullfile(scriptDir, sprintf('Figure_%d.png', f)), ...
                       'Resolution', figureDPI);
    end
    fprintf('Figures saved to %s\n', scriptDir);
end

% keep the results in the workspace
Results.specimens = S;  Results.steelExtensometer = ext;
Results.tables = cell2struct(tblList(:), matlab.lang.makeValidName(tblName(:)), 1);

%% =====================================================================
%  LOCAL FUNCTIONS
%  =====================================================================

function D = readMTS(p)
% Read an MTS793 specimen.dat export.  p may be the file itself or a
% folder (e.g. "Steel.dat") that contains specimen.dat.
    if isfolder(p), p = fullfile(p, 'specimen.dat'); end
    fid = fopen(p, 'r');
    if fid < 0, error('Cannot open %s', p); end
    hdr = cell(5, 1);
    for i = 1:5, hdr{i} = strtrim(fgetl(fid)); end
    C = textscan(fid, '%f %f %f', 'Delimiter', '\t', 'CollectOutput', true);
    fclose(fid);
    M = C{1};
    M = M(all(isfinite(M), 2), :);

    % find the columns by name (header line 4), default order F, x, strain
    names = lower(strsplit(hdr{4}, '\t'));
    col = [1 2 3];
    key = {'force', 'displacement', 'strain'};
    for j = 1:3
        hit = find(~cellfun(@isempty, strfind(names, key{j})), 1);
        if ~isempty(hit), col(j) = hit; end
    end
    D.force  = M(:, col(1));          % lbf
    D.disp   = M(:, col(2));          % in   (crosshead)
    D.strain = M(:, col(3));          % in/in (extensometer)
    D.header = hdr;
    D.file   = p;
end

function iR = findRupture(F, frac)
% Rupture = last point before the first one-sample load drop larger than
% frac*max(F), searched from the maximum load onward. If there is no such
% drop, the last data point is used.
    [Fmax, iM] = max(F);
    drops = find(-diff(F) > frac*Fmax);
    drops = drops(drops >= iM);
    if isempty(drops), iR = numel(F); else, iR = drops(1); end
end

function R = analyzeCurve(F, eps, dEps, strainRel, strainAbs, m, unc, opt, win, PSI2MPA)
% Full analysis of one engineering stress-strain curve.
%   F         load (lbf), already cut at rupture
%   eps       engineering strain, dEps its uncertainty (per point)
%   strainRel relative (scale) part of the strain uncertainty
%   strainAbs absolute part of the strain uncertainty
%   m         specimen struct (A0, dA0)
%   win       manual modulus window [lo hi] in MPa, NaN = automatic
    F = F(:); eps = eps(:); dEps = dEps(:);

    % ---- engineering stress and its uncertainty ----
    dF   = max(unc.loadRel*abs(F), unc.loadFloor);           % lbf
    sig  = F / m.A0 * PSI2MPA;                                % MPa
    dSig = abs(sig) .* sqrt((dF./max(abs(F),eps0())).^2 + (m.dA0/m.A0)^2);

    % ---- Young's modulus: linear fit before the ultimate point ----
    [~, iU0] = max(sig);
    fit = fitModulus(eps, sig, iU0, opt, win);
    E = fit.E;  b = fit.b;

    % ---- toe compensation ----
    % The fitted line crosses zero stress at eps_toe = -b/E. Strain is
    % shifted by eps_toe, and the toe region (points before the start of
    % the fit window) is replaced by the straight line from the origin to
    % the first fitted point.
    epsToe = -b / E;
    i1 = fit.i1;
    keep = (i1:numel(eps))';
    R.eps  = [0; eps(keep) - epsToe];
    R.sig  = [0; sig(keep)];
    R.dEps = [0; dEps(keep)];
    R.dSig = [0; dSig(keep)];
    Fc     = [0; F(keep)];
    R.epsToe = epsToe;
    R.fitIdx = (fit.i1:fit.i2) - i1 + 2;      % fit points in the new arrays

    % ---- modulus uncertainty ----
    % random part: larger of (a) regression standard error and (b) the
    %   absolute instrument errors (1 lbf floor, crosshead/extensometer
    %   floor) propagated through the least-squares slope
    % scale part: area, load-cell % of reading, gauge length / extensometer %
    sigFloor = unc.loadFloor / m.A0 * PSI2MPA;
    seMeas = sqrt(sigFloor^2 + (E*strainAbs)^2) / sqrt(fit.Sxx);
    dErand = max(fit.seE, seMeas);
    dEsys  = E * sqrt((m.dA0/m.A0)^2 + unc.loadRel^2 + strainRel^2);
    R.E  = E;
    R.dE = sqrt(dErand^2 + dEsys^2);
    R.R2 = fit.R2;  R.fitLo = fit.lo;  R.fitHi = fit.hi;  R.fitMode = fit.mode;

    % ---- ultimate (maximum stress) ----
    [R.su, R.iU] = max(R.sig);
    R.dsu = R.dSig(R.iU);  R.eu = R.eps(R.iU);  R.deu = R.dEps(R.iU);

    % ---- rupture (last point, data already cut at the load drop) ----
    R.sr = R.sig(end);  R.dsr = R.dSig(end);
    R.er = R.eps(end);  R.der = R.dEps(end);
    R.Fend = Fc(end);

    % ---- yield, 0.2 % offset ----
    % offset line: sigma = E*(eps - offset).  d = curve - line is positive
    % at the origin; the first + to - sign change is the yield point.
    d = R.sig - E*(R.eps - opt.offset);
    k = find(d(1:end-1) >= 0 & d(2:end) < 0, 1);
    if isempty(k)
        R.hasYield = false;
        [R.sy, R.ey, R.dsy, R.dey] = deal(NaN);
    else
        t = d(k) / (d(k) - d(k+1));                  % linear interpolation
        lerp = @(v) v(k) + t*(v(k+1) - v(k));
        R.hasYield = true;
        R.sy = lerp(R.sig);  R.ey = lerp(R.eps);
        R.dsy = lerp(R.dSig); R.dey = lerp(R.dEps);
    end

    % ---- modulus of toughness: area under the curve to rupture ----
    R.UT = trapz(R.eps, R.sig);                       % MPa = MJ/m^3
    dU_scale = R.UT * sqrt((m.dA0/m.A0)^2 + unc.loadRel^2 + strainRel^2);
    dU_floor = sigFloor * R.er;                       % 1 lbf floor over the whole curve
    dU_end   = abs(R.sr) * strainAbs;                 % shift of the end point
    R.dUT = sqrt(dU_scale^2 + dU_floor^2 + dU_end^2);

    % ---- modulus of resilience: sigma_y^2 / (2E) ----
    R.Ur  = R.sy^2 / (2*E);
    R.dUr = R.Ur * sqrt((2*R.dsy/R.sy)^2 + (R.dE/E)^2);
end

function fit = fitModulus(eps, sig, iU, opt, win)
% Linear fit sigma = E*eps + b.
% Automatic: every window that starts below opt.E_maxStart*max stress and
% spans opt.E_spanFrac*max stress (and >= opt.E_minPts points) is fitted;
% among the straight ones (R^2 >= opt.E_minR2) the steepest is used.
% Manual: all points (before the ultimate) inside [win(1) win(2)] MPa.
    e = eps(1:iU);  s = sig(1:iU);  smax = max(s);
    if all(isfinite(win))
        in = find(s >= min(win) & s <= max(win));
        if numel(in) < 3
            error('Manual modulus window [%g %g] MPa contains fewer than 3 points.', win(1), win(2));
        end
        fit = linFit(e(in), s(in));
        fit.i1 = in(1);  fit.i2 = in(end);  fit.mode = 'manual';
    else
        best = [];  cand = [];
        for i = 1:iU-1
            % window must start at positive stress (skips slack/preload)
            % and below E_maxStart of the maximum stress
            if s(i) <= 0 || s(i) > opt.E_maxStart*smax, continue; end
            j = find(s(i+1:iU) - s(i) >= opt.E_spanFrac*smax, 1) + i;
            if isempty(j), continue; end
            j = max(j, i + opt.E_minPts - 1);
            if j > iU, continue; end
            f = linFit(e(i:j), s(i:j));
            if f.E <= 0, continue; end
            f.i1 = i; f.i2 = j;
            cand = [cand, f]; %#ok<AGROW>
        end
        if isempty(cand)
            % very few points: fit everything up to the ultimate point
            fit = linFit(e, s); fit.i1 = 1; fit.i2 = iU; fit.mode = 'auto (all)';
        else
            R2 = [cand.R2];
            ok = R2 >= opt.E_minR2;
            if ~any(ok), ok = R2 >= max(R2) - 0.005; end   % fall back to the straightest
            Es = [cand.E];  Es(~ok) = -Inf;
            [~, ib] = max(Es);
            best = cand(ib);
            fit = best; fit.mode = 'auto';
        end
    end
    fit.lo = sig(fit.i1);  fit.hi = sig(fit.i2);
end

function f = linFit(x, y)
% Ordinary least squares y = E*x + b with slope standard error.
    x = x(:); y = y(:); n = numel(x);
    xm = mean(x); ym = mean(y);
    Sxx = sum((x - xm).^2);
    E = sum((x - xm).*(y - ym)) / Sxx;
    b = ym - E*xm;
    r = y - (E*x + b);
    SSt = sum((y - ym).^2);
    f.E = E; f.b = b; f.Sxx = Sxx;
    f.R2 = 1 - sum(r.^2)/max(SSt, realmin);
    if n > 2, f.seE = sqrt(sum(r.^2)/(n-2)/Sxx); else, f.seE = 0; end
    f.i1 = 1; f.i2 = n; f.mode = ''; f.lo = NaN; f.hi = NaN;
end

function h = plotCurve(x, y, dx, dy, c, ls, name, nEB)
% Stress-strain line plus error bars (x and y) at nEB evenly spaced points.
    hl = plot(x, y, ls, 'Color', c, 'LineWidth', 1.6, 'DisplayName', name);
    n = numel(x);
    k = unique(round(linspace(2, n, min(nEB, n-1))));
    errorbar(x(k), y(k), dy(k), dy(k), dx(k), dx(k), 'LineStyle', 'none', ...
        'Color', c, 'CapSize', 4, 'LineWidth', 0.8, 'HandleVisibility', 'off');
    % one invisible handle so the legend can show what the bars are
    he = errorbar(NaN, NaN, NaN, NaN, NaN, NaN, 'LineStyle', 'none', ...
        'Color', c, 'CapSize', 4, 'DisplayName', [name ' uncertainty (\pm)']);
    h = [hl, he];                     % graphics array: line + error-bar legend entry
end

function h = plotOffsetLine(R, sF, off, c, ls, name)
% 0.2 % offset line sigma = E*(eps - off), from zero stress to a bit past
% the yield point (or to the maximum stress if there is no yield point).
    if R.hasYield, sTop = min(1.15*R.sy, max(R.sig)); else, sTop = max(R.sig); end
    e2 = off + sTop/R.E;
    h = plot([off e2], [0 sTop]*sF, ls, 'Color', c, 'LineWidth', 1.2, 'DisplayName', name);
end

function h = plotPoints(R, sF, c)
% Ultimate, yield and rupture markers with their values in the legend.
    h = plot(R.eu, R.su*sF, '^', 'MarkerSize', 10, 'LineWidth', 1.5, ...
        'MarkerEdgeColor', 'k', 'MarkerFaceColor', c, ...
        'DisplayName', sprintf('Ultimate: %.4g, %.4g', R.su*sF, R.eu));
    if R.hasYield
        h(end+1) = plot(R.ey, R.sy*sF, 'o', 'MarkerSize', 9, 'LineWidth', 1.5, ...
            'MarkerEdgeColor', 'k', 'MarkerFaceColor', 'w', ...
            'DisplayName', sprintf('Yield (0.2%% offset): %.4g, %.4g', R.sy*sF, R.ey));
    else
        h(end+1) = plot(NaN, NaN, 'o', 'MarkerSize', 9, 'MarkerEdgeColor', 'k', ...
            'DisplayName', 'Yield (0.2% offset): N/A');
    end
    h(end+1) = plot(R.er, R.sr*sF, 'x', 'MarkerSize', 12, 'LineWidth', 2.5, ...
        'Color', 'k', 'DisplayName', sprintf('Rupture: %.4g, %.4g', R.sr*sF, R.er));
end

function newFigure(n, ttl)
% Numbered figure with a title.
    figure(n); clf;
    set(gcf, 'Color', 'w', 'Name', ttl, 'NumberTitle', 'off', ...
        'Position', [80+20*n, 80+10*n, 980, 620]);
    title(ttl, 'FontSize', 13);
    set(gca, 'FontSize', 11);
end

function c = pairCells(v, u)
% Values and uncertainties rounded together (2 significant figures on the
% uncertainty, value to the same decimal place), returned as an n-by-2 cell.
    v = v(:); u = u(:); c = cell(numel(v), 2);
    for i = 1:numel(v)
        if isfinite(u(i)) && u(i) > 0 && isfinite(v(i))
            p = 1 - floor(log10(u(i)));
            c{i,1} = round(v(i)*10^p)/10^p;
            c{i,2} = round(u(i)*10^p)/10^p;
        else
            c{i,1} = v(i); c{i,2} = u(i);
        end
    end
end

function y = roundSig(x, n)
% Round to n significant figures.
    y = x;
    nz = isfinite(x) & x ~= 0;
    p = n - 1 - floor(log10(abs(x(nz))));
    y(nz) = round(x(nz).*10.^p)./10.^p;
end

function [T, nm] = printTable(ttl, rowNames, colNames, data)
% Print an aligned table in the Command Window (NaN shown as N/A) and
% return it as a MATLAB table for the workspace / Excel export.
    str = cell(size(data));
    for i = 1:numel(data)
        v = data{i};
        if ischar(v), str{i} = v;
        elseif isempty(v) || ~isfinite(v), str{i} = 'N/A';
        else, str{i} = sprintf('%.6g', v);
        end
    end
    w0 = max(cellfun(@length, [rowNames(:); {'Quantity'}]));
    w = zeros(1, numel(colNames));
    for j = 1:numel(colNames)
        w(j) = max([length(colNames{j}); cellfun(@length, str(:,j))]) + 2;
    end
    line = repmat('-', 1, w0 + sum(w) + 2);
    fprintf('%s\n%s\n', ttl, line);
    fprintf('%-*s  ', w0, 'Quantity');
    for j = 1:numel(colNames), fprintf('%*s', w(j), colNames{j}); end
    fprintf('\n%s\n', line);
    for i = 1:numel(rowNames)
        fprintf('%-*s  ', w0, rowNames{i});
        for j = 1:numel(colNames), fprintf('%*s', w(j), str{i,j}); end
        fprintf('\n');
    end
    fprintf('%s\n\n', line);

    % MATLAB table (N/A kept as NaN in numeric columns)
    T = cell2table(data, 'VariableNames', matlab.lang.makeUniqueStrings(colNames), ...
                   'RowNames', matlab.lang.makeUniqueStrings(rowNames(:)));
    tok = regexp(ttl, '^Table\s+(\S+)', 'tokens', 'once');
    if isempty(tok), nm = 'Table'; else, nm = ['Table_' strrep(tok{1}, '.', '_')]; end
    nm = nm(1:min(end, 31));
end

function v = lookupValue(list, key, default)
% Value from a {key, value} cell list, or the default.
    hit = find(strcmp(list(:,1), key), 1);
    if isempty(hit), v = default; else, v = list{hit, 2}; end
end

function e = eps0()
% tiny number used to avoid division by zero
    e = 1e-12;
end

%% log_trial.m — record one trial from the Teensy into a CSV file
%  APEX Mechanics — E164 EMG prosthetic hand
%
%  Reads what apex_hand.ino prints (signal, on, off, grip, hand) straight
%  from the Teensy's USB port and saves it to trials/<trialName>.csv.
%  Also works with sensor_test.ino (raw, smooth).
%
%  BEFORE YOU RUN
%    1. Upload apex_hand.ino (or sensor_test.ino) to the Teensy.
%    2. CLOSE the Arduino Serial Monitor AND Serial Plotter.
%       Only one program can use the port at a time.
%    3. Set PORT below. To see your port, run:  serialportlist("available")
%         Windows: "COM5"     Mac: "/dev/cu.usbmodem12345601"
%    4. Change trialName for every trial so you don't overwrite one.
%
%  Run one trial per trial name, then run compare_trials.m.

clear; clc;

% ----------------------------- Settings ------------------------------
PORT        = "auto";            % "auto" finds the Teensy on a Mac, or type it e.g. "COM5"
trialName   = "trial04";         % <-- change for each trial (file name)
duration    = 65;                % seconds to record (after calibration)
recalibrate = false;             % true = send 'c' first and log the calibration
outDir      = "trials";          % folder the CSVs go in
% ---------------------------------------------------------------------

if ~exist(outDir, "dir"), mkdir(outDir); end
outFile = fullfile(outDir, trialName + ".csv");
if exist(outFile, "file")
    error("%s already exists. Change trialName so you don't overwrite it.", outFile);
end

if PORT == "auto"
    ports = serialportlist("available");
    mac = ports(contains(ports, "cu.usbmodem"));   % Teensy shows up like this on a Mac
    if isempty(mac)
        error("Couldn't find the Teensy. Is it plugged in and the Serial Monitor closed? Ports seen: %s", ...
              strjoin(ports, ", "));
    end
    PORT = mac(1);
    fprintf("Using port %s\n", PORT);
end
s = serialport(PORT, 115200);
configureTerminator(s, "CR/LF");   % Arduino println ends each line with \r\n
s.Timeout = 5;                      % calibration pauses ~3 s between messages
cleanup = onCleanup(@() delete(s)); % always release the port, even on Ctrl+C
flush(s);

% ---------------- Optional: recalibrate and record the result --------
calRest = NaN; calMax = NaN;
if recalibrate
    writeline(s, "c");
    disp("Calibrating — follow the Teensy LED / messages below:");
    while true
        line = readOneLine(s);
        if line == "", continue; end
        if startsWith(line, "CAL")
            disp(line);
            v = regexp(char(line), 'rest\s*=\s*([-\d.]+)\s+max\s*=\s*([-\d.]+)', 'tokens', 'once');
            if ~isempty(v), calRest = str2double(v{1}); calMax = str2double(v{2}); end
            if contains(line, "done"), break; end
        end
    end
end

% ------------------------------ Record -------------------------------
keys   = ["signal","on","off","grip","hand","raw","smooth"];
maxRows = ceil(duration * 80);                 % Teensy prints ~50 lines/s
data   = nan(maxRows, numel(keys));
t      = nan(maxRows, 1);
n = 0;

figure("Name", "Recording " + trialName, "Color", "w");
hSig  = animatedline("Color", [0 0.45 0.74], "LineWidth", 1.5);
hHand = animatedline("Color", [0.85 0.33 0.10], "LineWidth", 1.5);
xlabel("time (s)"); ylabel("%"); grid on; xlim([0 duration]);
legend(["signal (or smooth)", "hand position"], "Location", "northwest");
title("Recording " + trialName + " — flex and relax");

flush(s);
fprintf("Recording %s for %d s...\n", trialName, duration);
t0 = tic;
while toc(t0) < duration && n < maxRows
    line = readOneLine(s);
    if line == "" || startsWith(line, "CAL"), continue; end

    pairs = regexp(char(line), '(\w+):(-?[\d.]+)', 'tokens');
    if isempty(pairs), continue; end           % skip anything that isn't data

    n = n + 1;
    t(n) = toc(t0);
    for p = 1:numel(pairs)
        k = find(keys == string(pairs{p}{1}));
        if ~isempty(k), data(n, k) = str2double(pairs{p}{2}); end
    end

    % live plot (signal from apex_hand, or smooth from sensor_test)
    % (skipped if the plot window was closed — recording keeps going)
    if isvalid(hSig)
        y = data(n, 1); if isnan(y), y = data(n, 7); end
        if ~isnan(y), addpoints(hSig, t(n), y); end
        if ~isnan(data(n, 5)), addpoints(hHand, t(n), data(n, 5)); end
        drawnow limitrate
    end
end

% ------------------------------- Save --------------------------------
if n == 0
    error("No data came in. Is apex_hand.ino uploaded, calibrated, and the Serial Monitor closed?");
end
t = t(1:n); data = data(1:n, :);
used = any(~isnan(data), 1);                   % keep only columns that had data
T = array2table([t data(:, used)], "VariableNames", cellstr(["time_s" keys(used)]));
T.cal_rest = repmat(calRest, n, 1);            % calibration values (NaN if not recalibrated)
T.cal_max  = repmat(calMax,  n, 1);
writetable(T, outFile);
fprintf("Saved %d rows (%.0f lines/s) to %s\n", n, n / max(t(end), eps), outFile);

% ------------------------------ Helper -------------------------------
function line = readOneLine(s)
    % Returns one trimmed line, or "" if nothing arrived before the timeout
    line = "";
    try
        r = readline(s);
        if ~isempty(r) && ~ismissing(r), line = strtrim(string(r)); end
    catch
    end
end

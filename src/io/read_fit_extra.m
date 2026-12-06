function E = read_fit_extra(csvFile)
%READ_FIT_EXTRA  Laps and beat-to-beat RR intervals from a FitCSVTool CSV.
%
%   E = read_fit_extra(csvFile)
%
%   E.laps  table, one row per lap: start (datetime, UTC), dur [s] (timer time),
%           dist [m], v [m/s] (average speed of the lap), hr [bpm] (average)
%   E.rr    [s] RR intervals, in order (column). Recorded only with a chest strap
%           connected to the watch and "Log HRV" (Registra HRV) on. Each 'hrv'
%           message holds 5 slots; unused slots are 65535 and are dropped.
%           The messages have no time stamp: the cumulative sum of E.rr starts at
%           the start of the activity (check of 6 Dec 2026: 3460 s of RR in a
%           3441 s recording, i.e. complete).

FIT_EPOCH = 631065600;
lines = splitlines(fileread(csvFile));
lines = lines(startsWith(lines, 'Data,'));

rr = zeros(0, 1);
lap = zeros(0, 5);                                % start, dur, dist, v, hr
for i = 1:numel(lines)
    c = strsplit(strrep(lines{i}, '"', ''), ',', 'CollapseDelimiters', false);
    if numel(c) < 4, continue; end
    switch c{3}
        case 'hrv'
            for j = 4:3:numel(c)-1
                if strcmp(c{j}, 'time')
                    x = str2double(strsplit(c{j+1}, '|'));
                    rr = [rr; x(x > 0 & x < 60)'];  %#ok<AGROW>
                end
            end
        case 'lap'
            row = nan(1, 5);
            for j = 4:3:numel(c)-1
                switch c{j}
                    case 'start_time',         row(1) = str2double(c{j+1});
                    case 'total_timer_time',   row(2) = str2double(c{j+1});
                    case 'total_distance',     row(3) = str2double(c{j+1});
                    case 'enhanced_avg_speed', row(4) = str2double(c{j+1});
                    case 'avg_speed', if isnan(row(4)), row(4) = str2double(c{j+1}); end
                    case 'avg_heart_rate',     row(5) = str2double(c{j+1});
                end
            end
            lap = [lap; row];  %#ok<AGROW>
    end
end

start = datetime(lap(:,1) + FIT_EPOCH, 'ConvertFrom', 'posixtime', 'TimeZone', 'UTC');
E.laps = table(start, lap(:,2), lap(:,3), lap(:,4), lap(:,5), ...
    'VariableNames', {'start', 'dur', 'dist', 'v', 'hr'});
E.rr = rr;
end

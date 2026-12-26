function N = read_hrv_notes(file)
%READ_HRV_NOTES  Read the context notes of the morning HRV (data/raw/hrv/notes.csv).
%
%   N = read_hrv_notes(file)
%
%   File format (one row only on particular days; several rows per day allowed):
%       date,tag,note
%       2026-11-26,sleep_bad,slept 5 hours
%   Tags: sleep_bad, alcohol, sick, stress, travel, legs (free text is allowed).
%   The note is optional; a comma inside the note becomes a space.
%
%   N  table with one row per day: day (datetime), tag (string, tags joined by
%      ";"), note (string, notes joined by "; "). Empty table if the file is
%      missing or has no rows.

N = table(datetime.empty(0,1), strings(0,1), strings(0,1), 'VariableNames', {'day','tag','note'});
if ~isfile(file), return; end

% read line by line: a row may have no note ("2026-11-29,alcohol") and the last
% line may have no line break
L = regexp(fileread(file), '\r\n|\r|\n', 'split');
L = L(2:end);                                          % header
L = L(~cellfun(@(x) isempty(strtrim(x)), L));
d = cell(numel(L), 1);  tg = d;  nt = d;
for i = 1:numel(L)
    c = strsplit(L{i}, ',', 'CollapseDelimiters', false);
    c(end+1:3) = {''};                                 % missing tag/note -> empty
    d{i} = strtrim(c{1});  tg{i} = lower(strtrim(c{2}));
    nt{i} = strtrim(strjoin(c(3:end), ' '));           % commas inside the note are kept as spaces
end
ok = ~cellfun(@isempty, d);
d = d(ok);  tg = tg(ok);  nt = nt(ok);
if isempty(d), return; end

day = datetime(d, 'InputFormat', 'yyyy-MM-dd');
[u, ~, g] = unique(day);
N = table(u, strings(numel(u),1), strings(numel(u),1), 'VariableNames', {'day','tag','note'});
for i = 1:numel(u)
    tgs = string(tg(g == i));  tgs = unique(tgs(tgs ~= ""), 'stable');   % no repeated tags
    N.tag(i)  = strjoin(tgs, ';');
    N.note(i) = strjoin(string(nt(g == i & ~cellfun(@isempty, nt))), '; ');
end
end

function n = sync_hrvlogger(cfg)
%SYNC_HRVLOGGER  Copy new HRV Logger exports from Dropbox into the project folders.
%
%   n = sync_hrvlogger(cfg)    n = number of files copied
%
%   Source: cfg.hrv.dropbox (Dropbox\Apps\Heart Rate Variability Logger).
%   File names: <date>_<type>_<session name>.<csv|txt>, type = RR, HR, Features,
%   Events, RR_KUBIOS. The SESSION NAME decides the destination (rule of 21 Dec 2026):
%     - starts with "Validation", "Run" or "Workout" (any case) -> cfg.val.dir (runs);
%     - empty, or the default date name of the app ("23 Nov 2026", "1 Dec 26")
%       -> cfg.hrv.dir (morning measurements);
%     - anything else -> NOT copied, listed on screen (rename it in the app, or
%       copy it by hand into the right folder).
%   A file is copied only if a file with the same name is not already there, so
%   nothing in the project is ever overwritten. The originals stay in Dropbox.

n = 0;
src = cfg.hrv.dropbox;
if ~isfolder(src)
    fprintf('Dropbox folder of HRV Logger not found (%s): nothing synced.\n', src);
    return
end
if ~isfolder(cfg.hrv.dir), mkdir(cfg.hrv.dir); end
if ~isfolder(cfg.val.dir), mkdir(cfg.val.dir); end

f = [dir(fullfile(src, '*.csv')); dir(fullfile(src, '*.txt'))];
pat = '^\d{4}-\d{1,2}-\d{1,2}_(RR_KUBIOS|RR|HR|Features|Events)_(.*)\.(csv|txt)$';
datePat = '^\d{1,2} [A-Za-z]{3} (\d{2}|\d{4})$';
skipped = strings(0, 1);
for i = 1:numel(f)
    tok = regexp(f(i).name, pat, 'tokens', 'once');
    if isempty(tok), continue; end
    name = strtrim(tok{2});
    if ~isempty(regexpi(name, '^(validation|run|workout)', 'once'))
        dst = cfg.val.dir;
    elseif isempty(name) || ~isempty(regexp(name, datePat, 'once'))
        dst = cfg.hrv.dir;
    else
        skipped(end+1) = string(name); %#ok<AGROW>
        continue
    end
    if ~isfile(fullfile(dst, f(i).name))
        copyfile(fullfile(src, f(i).name), fullfile(dst, f(i).name));
        n = n + 1;
    end
end
fprintf('HRV Logger sync: %d new file(s) copied from Dropbox.\n', n);
skipped = unique(skipped);
for k = 1:numel(skipped)
    fprintf('  NOT copied, session name not recognised: "%s"\n', skipped(k));
end
end

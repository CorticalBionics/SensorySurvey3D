function filteredTable = filter_electrode_comments(tl_table)
%FILTER_ELECTRODE_COMMENTS Keep the last Electrode comment per session run.
%
%   filteredTable = filter_electrode_comments(tl_table) keeps only rows
%   whose comment matches "Electrode [X]: ...", where X is an integer array.
%   For each participant/session, consecutive rows with the same X are
%   condensed to the last row in the run.

arguments
    tl_table table
end

requiredVars = ["participant", "session", "comment"];
missingVars = setdiff(requiredVars, string(tl_table.Properties.VariableNames));
if ~isempty(missingVars)
    error("filter_electrode_comments:MissingVariable", ...
        "Input table is missing variable(s): %s", strjoin(missingVars, ", "));
end

if isempty(tl_table)
    filteredTable = tl_table([]);
    return
end

comments = string(tl_table.comment);
comments(ismissing(comments)) = "";

nRows = height(tl_table);
isValid = false(nRows, 1);
electrodeKey = strings(nRows, 1);

for i = 1:nRows
    tok = regexp(comments(i), '^Electrode\s*\[([^\]]+)\]:', 'tokens', 'once');
    if isempty(tok)
        continue
    end

    values = regexp(tok{1}, '-?\d+', 'match');
    if isempty(values)
        continue
    end

    electrodeKey(i) = join(string(str2double(values)), ",");
    isValid(i) = true;
end

keep = false(nRows, 1);
[groupID, ~] = findgroups(tl_table(:, ["participant", "session"]));

validGroups = unique(groupID(isValid));
for g = validGroups.'
    idx = find(groupID == g & isValid);
    keys = electrodeKey(idx);

    runEnd = [keys(1:end-1) ~= keys(2:end); true];
    keep(idx(runEnd)) = true;
end

filteredTable = tl_table(keep, :);
end
